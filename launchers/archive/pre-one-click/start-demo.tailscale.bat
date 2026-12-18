@echo off
setlocal DisableDelayedExpansion
set "TAILSCALE_HOST=chargeops.example.invalid"
if exist "%~dp0..\..\..\.tailscale-host.local" set /p "TAILSCALE_HOST="<"%~dp0..\..\..\.tailscale-host.local"
title ChargeOps 1-Click Full-Stack Demo Launcher
set "ROOT_DIR=%~dp0"
cd /d "%ROOT_DIR%"
set "FRONTEND_DIR=%ROOT_DIR%..\..\chargeops-frontend"

echo =====================================================================
echo           CHARGEOPS - KHOI DONG HE THONG DEMO FULL-STACK
echo =====================================================================
echo.
echo [1/4] Dang build va khoi chay cac Docker container (Demo Full-Stack)...
echo       - PostgreSQL + PostGIS (port 5432)
echo       - Redis (port 6379)
echo       - Elasticsearch (port 9200, local only)
echo       - Keycloak IAM (port 8080)
echo       - Backend Spring Boot API (port 8081)
echo       - Web Portal Nginx (port 5173)
echo       - Mailpit (port 1025 / 8025)
echo.

docker compose -f docker-compose.demo.yml --env-file .env up --build -d --wait --wait-timeout 240

if %ERRORLEVEL% NEQ 0 (
    echo [LOI] Khong the khoi chay Docker Compose! Vui long kiem tra Docker Desktop da bat chua.
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo [2/4] Kiem tra trang thai cac container Docker...
docker compose -f docker-compose.demo.yml ps

echo.
echo [3/4] Khoi dong Driver Mobile App (Expo Metro - Port 8082)...
start "ChargeOps - Driver Mobile (Expo Port 8082)" cmd /k "cd /d "%FRONTEND_DIR%\chargeops-driver-mobile" && echo Dang chay Driver Mobile... && npm start"

echo.
echo [4/4] Dang kich hoat Tailscale Funnel cong khai qua Internet...
echo       Resetting legacy configuration...
tailscale funnel reset >nul 2>&1
setlocal EnableDelayedExpansion
echo   - Web Portal ^& Services (443)  -^> https://!TAILSCALE_HOST!/
tailscale funnel --bg --https=443 http://127.0.0.1:8088

echo   - Driver Mobile Web (8443)      -^> https://!TAILSCALE_HOST!:8443/
endlocal
tailscale funnel --bg --https=8443 http://localhost:8082

echo.
echo Kiem tra trang thai Tailscale Funnel:
tailscale funnel status

echo.
echo =====================================================================
echo                    HE THONG DEMO DA SAN SANG!
echo =====================================================================
setlocal EnableDelayedExpansion
echo * Web Portal (Console):     https://!TAILSCALE_HOST!/
echo * Driver Mobile (Web):      https://!TAILSCALE_HOST!:8443/
echo * Mobile Driver (Expo Go):  Quet ma QR tren cua so Expo (8082)
echo * Keycloak Account:         https://!TAILSCALE_HOST!/realms/chargeops/account/
echo * Grafana Dashboard:        https://!TAILSCALE_HOST!/grafana/
echo * Backend Swagger:          http://localhost:8081/swagger-ui.html
echo * SePay Webhook Endpoint:   https://!TAILSCALE_HOST!/api/v1/webhooks/sepay
endlocal
echo * Mailpit Web Mailbox:      http://localhost:8025/
echo * Elasticsearch (local):    http://localhost:9200/
echo =====================================================================
echo.
echo Meo xem log:
echo   - Backend API:    docker logs -f chargeops-backend-demo
echo   - Keycloak:       docker logs -f chargeops-keycloak-demo
echo.
echo Khi ket thuc buoi demo, ban co the tat bang:
echo   stop-demo.bat
echo =====================================================================
pause
