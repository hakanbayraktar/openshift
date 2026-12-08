# M03 — Container Temelleri: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Yalnızca modülde öğretilen komutlar. Kural: image'ı **tam adla** ve **sürüm tag'iyle** yazın (`registry.access.redhat.com/ubi10/ubi:10.3`); `sudo podman` değil `podman` (rootless).

## Container yaşam döngüsü

```bash
podman run -d --name m03-web -p 8080:8080 IMAGE   # yeni container: arka plan, ad, port
podman run --rm IMAGE KOMUT                       # bitince sil; KOMUT, CMD'yi ezer
podman run -it IMAGE bash                         # etkileşimli shell (-i girdi, -t terminal)
podman ps ; podman ps -a --filter name=m03-       # çalışanlar ; durmuşlar dahil, ada göre
podman stop AD ; podman start AD ; podman restart AD
podman rm AD ; podman rm -f -t 0 AD               # sil ; çalışıyorsa hemen durdurup sil
```

## İnceleme ve hata ayıklama

```bash
podman exec AD KOMUT ; podman exec -it AD bash    # ÇALIŞAN container'da komut
podman logs --tail 5 AD ; podman logs -f AD       # son 5 satır ; canlı izle
podman inspect --format '{{.State.ExitCode}}' AD  # tek alan (Go şablonu): çıkış kodu
podman inspect --format '{{.State.Pid}}' AD       # ana makinedeki PID
podman top AD pid user huser args                 # süreçler (huser = ana makinedeki UID)
podman port AD ; podman stats --no-stream         # yayımlanan portlar ; CPU/bellek
```

## Port, ortam değişkeni, volume

```bash
-p 8081:8080                  # ANA MAKİNE:CONTAINER ("dışarıdan içeriye")
-e AD=DEĞER ; --env-file f.env  # ortam değişkeni (sır koymayın: inspect'te görünür)
podman volume create m03-data ; podman volume ls ; podman volume inspect --format '{{.Mountpoint}}' m03-data
-v m03-data:/srv/site         # adlandırılmış volume (container silinince veri kalır)
-v "$HOME/m03/site":/srv/site:Z   # bind mount; RHEL'de :Z (yalnızca lab dizinine)
podman volume rm m03-data     # kullanımdaysa hata verir
```

## Image ve registry

```bash
podman images ; podman images --digests           # yerel image'lar ; digest sütunu
podman search --list-tags --limit 1000 REGISTRY/DEPO   # registry'deki tag'ler
podman pull IMAGE ; podman tag KAYNAK YENİ_AD     # indir ; ikinci ad ver (kopya değil)
podman image inspect --format '{{.Config.User}}' IMAGE # meta veri (User, Cmd, ExposedPorts…)
podman history --no-trunc IMAGE                   # katmanlar ve komutları (sır sızdırabilir)
podman login quay.io ; podman push IMAGE ; podman logout quay.io
podman push --tls-verify=false localhost:5050/hello-web:v2   # yalnızca yerel HTTP lab registry
podman rmi IMAGE
```

## `Containerfile` ve build

```bash
podman build -t localhost/hello-web:v1 .          # sondaki . = build bağlamı
podman build -f Containerfile.v3 -t localhost/hello-web:v3 .   # farklı dosya adı
podman build --no-cache -t IMAGE .                # önbelleği kullanma
```

| Yönerge | Anlamı |
|---|---|
| `FROM` | taban image (tam ad + sürüm tag'i; `AS ad` ile aşama adı) |
| `RUN` | build sırasında komut; kurulum + `dnf clean all` **aynı satırda** |
| `COPY` / `COPY --from=aşama` | bağlamdan / önceki aşamadan dosya kopyala |
| `WORKDIR` · `ENV` · `EXPOSE` | çalışma dizini · varsayılan değişken · portu **belgeler** (yayımlamaz) |
| `USER 1001` | root olmayan kullanıcı; `RUN`'lardan **sonra** |
| `CMD ["…"]` / `ENTRYPOINT` | varsayılan komut (JSON biçimi; `podman run IMAGE KOMUT` ezer) / sabit komut |

Önbellek sırası: seyrek değişen (paket kurulumu) **başa**, sık değişen (`COPY app.py`) **sona**. Gizli dosyalar için `.containerignore`.

## Rootless ve rastgele UID (OpenShift)

```bash
podman unshare cat /proc/self/uid_map             # container UID → ana makine UID eşlemesi
grep "^$(id -un):" /etc/subuid /etc/subgid        # alt UID aralığınız
podman run --rm --user 12345:0 IMAGE id           # OpenShift taklidi: rastgele UID + root grubu
cat /proc/sys/net/ipv4/ip_unprivileged_port_start # 1024: rootless'ta 1024 altı port yok
```

Image'da: `RUN chgrp -R 0 /app && chmod -R g=u /app` ve `USER 1001`. `chmod 777` değil. Rootless = ana makineyi korur; `USER` = container içindeki süreci.

## Pod ve Kubernetes YAML

```bash
podman pod create --name m03-pod -p 8080:8080     # port Pod'a yayımlanır
podman run -d --pod m03-pod --name m03-pod-web IMAGE   # container'ı Pod'a kat (-p yazılmaz)
podman pod ps ; podman ps -a --pod ; podman pod rm -f m03-pod
podman kube generate m03-pod -f m03-pod.yaml      # Pod → apiVersion: v1, kind: Pod
podman kube play m03-pod.yaml ; podman kube down m03-pod.yaml
```

## Temizlik ve yer açma

```bash
podman system df                                  # disk kullanımı
podman rm -f m03-web ; podman rmi IMAGE ; podman image prune   # hedefli temizlik (<none> image'lar)
```

> **Uyarı:** `podman image prune -a`, `podman container prune`, `podman system prune`, `podman volume prune` yalnızca kursa ait olanı değil, **kullanıcınıza ait kullanılmayan her şeyi** siler. Önce `podman ps -a`, `podman images`, `podman volume ls` ile bakın.

## Çıkış kodları ve en sık üç hata

| Kod | Anlam | | Hata | Çözüm |
|---|---|---|---|---|
| `0` | iş bitti (hata değil) | | `address already in use` | başka port: `-p 8081:8080` ; `podman ps --format '{{.Names}} {{.Ports}}'` |
| `1` | uygulama hatası: `podman logs` | | kısa image adı (`short-name ...`) | tam adı yazın: `registry.access.redhat.com/ubi10/ubi:10.3` |
| `125` / `126` / `127` | Podman / çalıştırılamadı / komut yok | | bind mount `Permission denied` | `:Z` ekleyin (`ls -Z` ile etiketi görün); SELinux'u kapatmayın |
| `137` | `SIGKILL` (128+9): stop 10 sn bekledi | | `the container name ... is already in use` | `podman start AD` veya `podman rm AD` |

> **Hatırlatma:** Ana süreç (PID 1) bitince container biter. Container içindeki `localhost` container'ın kendisidir (aynı Pod'dakiler paylaşır). Ana makineden `hello-web`/Python sunucusuna `curl http://127.0.0.1:PORT/` ile bağlanın (`localhost` IPv6'ya gider, boş döner). `EXPOSE` portu yayımlamaz. `latest` en yeni demek değildir; değişmez kimlik digest'tir. Silinen sır önceki katmanda kalır. Teşhis: `podman ps -a` → `podman logs` → `podman inspect` çıkış kodu.
