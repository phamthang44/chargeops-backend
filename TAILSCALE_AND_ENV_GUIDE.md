# ChargeOps — NGINX Development Gateway & Tailscale Funnel

## Hostname Tailscale tr?n m?y local

T?o t?p `.tailscale-host.local` ? th? m?c g?c c?a repo, g?m m?t d?ng hostname l?y t? `tailscale funnel status` (kh?ng k?m giao th?c, c?ng ho?c ???ng d?n). V? d? d?ng `chargeops.example.invalid` d??i ??y. Thay hostname m?u khi ?i?n URL v?o c?u h?nh m?i tr??ng tr?n m?y. Git b? qua t?p c?u h?nh local n?y. Khi chuy?n sang domain c?ng khai, script `scripts/configure-public-domain.py` d?ng hostname local ?? c?p nh?t c? URL c? trong c?c bi?n ngo?i m?u.

## Mục tiêu

Trình duyệt và mobile chỉ biết một public origin:

```text
https://chargeops.example.invalid
```

Không service nào tự đăng ký path với Funnel. Funnel chỉ chuyển toàn bộ HTTPS
443 vào NGINX gateway; NGINX là nơi duy nhất quyết định request đi đâu.

```text
Internet / Mobile
        │
        ▼
Tailscale Funnel :443
        │
        ▼
127.0.0.1:8088 → chargeops-gateway (NGINX)
        ├── /             → Web Portal / Vite :5173
        ├── /api/         → Spring Boot :8081
        ├── /realms/      → Keycloak :8080
        ├── /resources/   → Keycloak :8080
        ├── /.well-known/ → Keycloak :8080
        └── /grafana/     → Grafana :3000
```

Prometheus, Loki và Alloy chỉ chạy trong Docker network. Trình duyệt xem dữ
liệu của chúng qua Grafana, không truy cập trực tiếp.

## Development workflow

1. Chạy Web Portal bằng Vite trên port `5173`.
2. Chạy Spring Boot trên port `8081`.
3. Chạy `start-funnel.bat` tại repository frontend.

Script sẽ:

1. Khởi động `chargeops-gateway` và các dependency Docker.
2. Kiểm tra `http://127.0.0.1:8088/healthz`.
3. Xóa cấu hình Funnel nhiều path/cổng cũ bằng `tailscale funnel reset`.
4. Tạo đúng một Funnel `443 → http://127.0.0.1:8088`.

Local gateway cũng dùng được mà không cần Tailscale (chỉ cho API test nội bộ):

```text
http://localhost:8088
http://localhost:8088/api/v1/stations
http://localhost:8088/realms/chargeops/.well-known/openid-configuration
http://localhost:8088/grafana/
```

> ⚠️ **BẮT BUỘC CHO GOOGLE OAUTH**:
> Tuyệt đối **KHÔNG dùng `http://localhost:8088`** để kiểm thử đăng nhập Google (Social Login).
> Google Cloud Console chỉ đăng ký Authorized redirect URI với domain HTTPS:
> `https://chargeops.example.invalid/realms/chargeops/broker/google/endpoint`
> Do đó, mọi client và agent phải truy cập qua `https://chargeops.example.invalid`. Truy cập qua port 8088 sẽ gây lỗi `redirect_uri_mismatch` từ Google.

## Public URLs

| Chức năng | URL |
|---|---|
| Web Portal | `https://chargeops.example.invalid` |
| Backend API | `https://chargeops.example.invalid/api/v1` |
| Keycloak issuer | `https://chargeops.example.invalid/realms/chargeops` |
| Grafana | `https://chargeops.example.invalid/grafana/` |

Không dùng port `8443` nữa.

## Driver mobile app

Mobile native không cần một Funnel riêng. App chỉ là client gọi API/OIDC qua
cùng gateway:

```dotenv
EXPO_PUBLIC_KEYCLOAK_ISSUER_URL=https://chargeops.example.invalid/realms/chargeops
EXPO_PUBLIC_KEYCLOAK_ACCOUNT_URL=https://chargeops.example.invalid/realms/chargeops/account
EXPO_PUBLIC_API_BASE_URL=https://chargeops.example.invalid
EXPO_PUBLIC_OWNER_PORTAL_URL=https://chargeops.example.invalid
```

Các service mobile tự thêm `/api/v1` vào base URL. Keycloak trả kết quả đăng
nhập về deep link native, ví dụ `chargeops://auth/callback`.

Port `8082` chỉ phục vụ Expo Metro/Expo Web trong quá trình phát triển:

- Expo Go có thể tải bundle qua LAN, QR hoặc Expo tunnel.
- API và Keycloak vẫn đi qua public gateway ở trên.
- Bản APK/IPA production không phụ thuộc Metro port `8082`.

Nếu cần public hóa bản **Expo Web** của driver, phải cấu hình một base path riêng
như `/driver-app/`; không đặt nó ở `/` vì `/` đã dành cho Web Portal.

## Keycloak URLs cần cập nhật

Grafana client `chargeops-observability`:

```text
Valid redirect URI:
https://chargeops.example.invalid/grafana/login/generic_oauth

Web origin:
https://chargeops.example.invalid
```

Web Portal client `chargeops-web`:

```text
Valid redirect URI:
https://chargeops.example.invalid/*

Web origin:
https://chargeops.example.invalid
```

Mobile client giữ redirect URI native chính xác theo app, ví dụ:

```text
chargeops://auth/callback
```

## Troubleshooting

```powershell
# Gateway local
curl.exe http://127.0.0.1:8088/healthz

# Xem trạng thái container
docker compose ps

# Kiểm tra NGINX
docker compose exec gateway nginx -t

# Xem cấu hình Funnel duy nhất
tailscale funnel status
```

Kết quả Funnel mong đợi:

```text
https://chargeops.example.invalid (Funnel on)
|-- / proxy http://127.0.0.1:8088
```

Nếu `/` trả `502`, kiểm tra Vite port `5173`. Nếu `/api` trả `502`, kiểm tra
Spring Boot port `8081`. Nếu `/realms` hoặc `/grafana` trả `502`, kiểm tra
container Keycloak/Grafana.
