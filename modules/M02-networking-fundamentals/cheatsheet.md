# M02 — Ağ Temelleri: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Yalnızca modülde öğretilen komutlar ve tablolar. Teşhis sırası: **IP → route → DNS → port → HTTP/TLS**.

## Yedi durak (bir web isteği)

| 1 Adres (DHCP) | 2 DNS | 3 Ağ geçidi (ARP) | 4 NAT | 5 TCP portu | 6 TLS | 7 HTTP |
|---|---|---|---|---|---|---|

## Adres, route, DHCP

```bash
ip -br addr ; ip addr show enp1s0     # adres, maske, arayüz durumu
ip route                              # routing tablosu (default via = ağ geçidi)
ip route get 8.8.8.8                  # çekirdek bu hedef için ne yapar?
ip neigh                              # komşu (ARP) tablosu, MAC adresleri
ping -c 3 8.8.8.8 ; tracepath -n 8.8.8.8   # ulaşım / atlamalar (ICMP kapalı olabilir)
nmcli device status                   # NetworkManager arayüz durumu
nmcli -f DHCP4 device show enp1s0     # DHCP'nin verdiği adres, ağ geçidi, DNS, kira
ipcalc 172.20.37.200/20               # alt ağ hesabını doğrula
```

## DNS

```bash
dig example.com ; dig +short example.com MX ; dig +noall +answer example.com A
dig -x 8.8.8.8 ; dig @8.8.8.8 example.com ; dig +trace example.com
host -t MX redhat.com
getent ahosts example.com             # uygulamanın gördüğü (/etc/hosts dahil)
cat /etc/resolv.conf                  # çözümleyici (nameserver, search)
```

## Port, HTTP, TLS

```bash
ss -tln ; sudo ss -tulnp              # dinlenen TCP / TCP+UDP portları + süreç
curl -I http://127.0.0.1:8080/        # yalnızca başlıklar
curl -s -o /dev/null -w '%{http_code}\n' URL   # yalnızca durum kodu
curl -v -o /dev/null https://example.com/      # adım adım: DNS, TCP, TLS, HTTP
curl -v --resolve ad:443:203.0.113.10 https://ad/   # DNS'siz test (Host + SNI)
curl --cacert cert.pem URL            # kendi CA'nıza güvenin (-k: yalnızca geçici)
openssl s_client -connect example.com:443 -servername example.com
openssl x509 -in cert.pem -noout -subject -issuer -dates -ext subjectAltName
```

## CIDR (kullanılabilir host = 2^(32−ön ek) − 2)

| Ön ek | Maske | Blok | Host |
|---|---|---|---|
| /20 | 255.255.240.0 | 16 (3. oktet) | 4.094 |
| /24 | 255.255.255.0 | 256 | 254 |
| /25 | 255.255.255.128 | 128 | 126 |
| /26 | 255.255.255.192 | 64 | 62 |
| /27 | 255.255.255.224 | 32 | 30 |
| /28 | 255.255.255.240 | 16 | 14 |
| /29 | 255.255.255.248 | 8 | 6 |
| /30 | 255.255.255.252 | 4 | 2 |

Yöntem: ilginç oktet → blok = 256 − maske değeri → adresin düştüğü blok = ağ adresi; sonraki blok − 1 = yayın. Özel aralıklar: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`. Özel amaçlı: `127.0.0.0/8` (loopback), `169.254.0.0/16` (link-local).

## DNS kayıtları ve portlar

| Kayıt | Anlamı | Kayıt | Anlamı |
|---|---|---|---|
| A / AAAA | ad → IPv4 / IPv6 | NS | yetkili ad sunucusu |
| CNAME | takma ad (başka ada) | PTR | ters kayıt (IP → ad) |
| MX | e-posta sunucusu | TXT | serbest metin (SPF vb.) |

| Port | Servis | Port | Servis |
|---|---|---|---|
| 22 | SSH | 53 | DNS (UDP+TCP) |
| 80 / 443 | HTTP / HTTPS | 67/68 | DHCP |
| 6443 | Kubernetes/OpenShift API | 8080 / 8443 | root olmayan uygulamalar |

## HTTP durum kodları ve sık hatalar

| Aile | Anlam | Not |
|---|---|---|
| 2xx | başarılı | 200 OK |
| 3xx | yönlendirme | 301 kalıcı, 302 geçici |
| 4xx | istemci hatası | 401 kimlik, 403 yetki, 404 yok |
| 5xx | sunucu / ara katman | 502, 503, 504: arkadaki uygulamaya ulaşılamıyor |

| Belirti | Anlam | Bak |
|---|---|---|
| `Could not resolve host` (6) | ad çözülemiyor | `getent ahosts`, `dig`, `/etc/hosts`, `/etc/resolv.conf` |
| `Connection refused` (7), hızlı | makineye ulaşıldı, portta kimse yok | `ss -tlnp`, servis, dinleme adresi (`127.0.0.1` mi?) |
| `timed out` (28), yavaş | paket kayboluyor / güvenlik duvarı / yanlış IP | `ip route get`, `tracepath -n` |
| `SSL certificate problem` (60) | kendinden imzalı, ad uyuşmazlığı, süre dolmuş | `openssl s_client`, `--cacert` |
| `dig` ile `getent` farklı | `/etc/hosts`'ta eski satır | `grep AD /etc/hosts` |

> **Hatırlatma:** `dig` ve `host` `/etc/hosts`'a bakmaz. `ping` yanıtı yoksa hedef kapalı olmayabilir (ICMP engelli). Aynı alt ağda mı? Her iki adrese de aynı maskeyi uygulayıp ağ adreslerini karşılaştırın. TTL dolmadan DNS değişikliği herkese yansımaz.
