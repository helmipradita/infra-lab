# 10 - Port Forwarding vs Reverse Proxy

Dokumen ini menjelaskan perbedaan port forwarding dan reverse proxy dalam konteks lab ini: EC2, Docker Compose, Grafana, Portainer, Prometheus, dan Traefik.

## Mental model singkat

```text
Terraform = bikin server dan buka pintu jaringan
Ansible   = install runtime dan deploy container
Docker    = menjalankan app/container
Traefik   = pintu masuk HTTP yang mengarahkan request
Grafana   = app di belakang Traefik
```

Analogi:

```text
Port forwarding = setiap ruangan punya pintu luar sendiri
Reverse proxy   = satu resepsionis depan, dia arahkan tamu ke ruangan yang benar
```

## Port forwarding

Port forwarding berarti traffic dari port di host/server diteruskan ke port di container/service.

Contoh:

```text
public-ip:3000 -> container grafana:3000
public-ip:9000 -> container portainer:9000
```

Di Docker Compose:

```yaml
ports:
  - "3000:3000"
```

Formatnya:

```text
host_port:container_port
```

Artinya:

```text
port 3000 di EC2 -> port 3000 di container
```

### Diagram port forwarding

```mermaid
flowchart LR
    User[Browser] -->|"http://54.x.x.x:3000"| Host3000["EC2 host port 3000"]
    User -->|"http://54.x.x.x:9000"| Host9000["EC2 host port 9000"]

    Host3000 --> Grafana["Grafana container :3000"]
    Host9000 --> Portainer["Portainer container :9000"]
```

Kelebihan:

- sederhana
- cepat untuk lab/debug
- tidak butuh reverse proxy

Kekurangan:

- user harus tahu port setiap service
- security group jadi banyak port terbuka
- tidak rapi kalau service makin banyak
- susah kalau ingin domain/subdomain clean

## Reverse proxy

Reverse proxy berarti ada satu service di depan yang menerima request HTTP/HTTPS, lalu meneruskan request ke service yang benar berdasarkan rule.

Contoh dengan path:

```text
http://54.x.x.x/grafana/    -> container grafana:3000
http://54.x.x.x/portainer/  -> container portainer:9000
http://54.x.x.x/prometheus/ -> container prometheus:9090
```

Contoh dengan domain/subdomain:

```text
grafana.example.com    -> container grafana:3000
portainer.example.com  -> container portainer:9000
prometheus.example.com -> container prometheus:9090
api.example.com        -> container api:8080
```

### Diagram reverse proxy path routing

```mermaid
flowchart LR
    User[Browser] -->|"http://54.x.x.x/grafana/"| Traefik["Traefik :80/:443"]
    User -->|"http://54.x.x.x/portainer/"| Traefik
    User -->|"http://54.x.x.x/prometheus/"| Traefik

    Traefik -->|"PathPrefix /grafana"| Grafana["Grafana :3000"]
    Traefik -->|"PathPrefix /portainer"| Portainer["Portainer :9000"]
    Traefik -->|"PathPrefix /prometheus"| Prometheus["Prometheus :9090"]
```

### Diagram reverse proxy host/domain routing

```mermaid
flowchart LR
    User[Browser] -->|"grafana.example.com"| Traefik["Traefik :80/:443"]
    User -->|"portainer.example.com"| Traefik
    User -->|"api.example.com"| Traefik

    Traefik -->|"Host grafana.example.com"| Grafana["Grafana :3000"]
    Traefik -->|"Host portainer.example.com"| Portainer["Portainer :9000"]
    Traefik -->|"Host api.example.com"| API["Backend API :8080"]
```

Kelebihan:

- cukup expose port 80/443 ke publik
- user tidak perlu tahu port internal container
- cocok untuk domain/subdomain
- bisa tambah middleware seperti auth, redirect, rate limit
- cocok untuk monitoring karena Traefik punya metrics Prometheus

Kekurangan:

- butuh setup tambahan
- path-based routing kadang perlu config khusus per app
- beberapa app lebih nyaman pakai subdomain daripada path prefix

## Perbandingan cepat

```text
Port forwarding:
public-ip:3000 -> Grafana
public-ip:9000 -> Portainer

Reverse proxy:
public-ip/grafana       -> Grafana
grafana.example.com     -> Grafana
public-ip/portainer     -> Portainer
portainer.example.com   -> Portainer
```

Port forwarding fokus ke **port**.

Reverse proxy fokus ke **HTTP routing**.

## Istilah penting

### Host port

Port yang terbuka di server/EC2.

Contoh:

```text
54.x.x.x:3000
```

`3000` adalah host port.

### Container port

Port di dalam container.

Contoh:

```text
grafana container:3000
```

### Port publishing / port mapping

Mapping dari host port ke container port.

```yaml
ports:
  - "3000:3000"
```

Artinya:

```text
host port 3000 -> container port 3000
```

### Upstream / backend service

Service tujuan di belakang reverse proxy.

Contoh:

```text
Traefik -> Grafana
```

Grafana disebut upstream/backend service.

### Routing rule

Aturan reverse proxy untuk memilih service.

Contoh Traefik:

```text
PathPrefix(`/grafana`)
Host(`grafana.example.com`)
```

### Path-based routing

Routing berdasarkan path URL.

```text
/public-ip/grafana
/public-ip/api
/public-ip/portainer
```

Ini cocok sebelum punya domain.

### Host-based routing

Routing berdasarkan domain/subdomain.

```text
grafana.example.com
api.example.com
portainer.example.com
```

Ini lebih clean kalau sudah punya domain.

### TLS / HTTPS termination

Reverse proxy yang menangani HTTPS certificate di depan.

Flow:

```mermaid
flowchart LR
    Browser -->|HTTPS| Traefik["Traefik\nTLS termination"]
    Traefik -->|HTTP internal Docker network| App["Container app"]
```

Artinya browser aman pakai HTTPS, sementara komunikasi internal ke container bisa tetap HTTP di Docker network.

### Middleware

Fitur tambahan di tengah request.

Contoh:

```text
auth
rate limit
redirect HTTP ke HTTPS
strip prefix
add security headers
```

### StripPrefix

Kalau user buka:

```text
http://54.x.x.x/grafana/login
```

Tapi aplikasi di container expect path:

```text
/login
```

Maka reverse proxy bisa menghapus prefix `/grafana` sebelum request sampai ke app.

```text
/grafana/login -> /login
```

Itu disebut `StripPrefix`.

### Service discovery

Reverse proxy otomatis membaca service/container yang tersedia.

Traefik bisa membaca Docker labels:

```yaml
labels:
  - "traefik.enable=true"
```

Jadi kita tidak perlu selalu menulis upstream manual seperti di Nginx.

### EntryPoint

Di Traefik, entrypoint adalah port masuk.

Contoh:

```text
web       = :80
websecure = :443
metrics   = :8082
```

### Docker network

Jalur komunikasi antar container.

Kalau Traefik dan Grafana ada di network yang sama:

```text
Traefik -> grafana:3000
```

Grafana tidak harus expose port `3000` ke internet langsung.

## Relevansi untuk project ini

Saat ini lab masih boleh pakai port forwarding untuk debug:

```text
http://<public-ip>:3000
http://<public-ip>:9000
http://<public-ip>:9090
```

Tapi arah yang lebih rapi adalah:

```text
http://<public-ip>/grafana/
http://<public-ip>/portainer/
http://<public-ip>/prometheus/
```

Atau nanti saat punya domain:

```text
grafana.<domain>
portainer.<domain>
prometheus.<domain>
api.<domain>
```

Dengan begitu security group bisa semakin sederhana:

```text
22  SSH
80  HTTP
443 HTTPS
```

Service internal tetap jalan di port masing-masing, tapi tidak perlu semua port dibuka langsung ke publik.
