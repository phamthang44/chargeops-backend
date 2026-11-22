---
status: implemented-pending-verification
---
# Owner MCP connection confirmation and tool catalog V1

**Problem** — Trang AI Agents hiện hướng dẫn lệnh kết nối Codex và Claude Code, nhưng Owner không thấy ChargeOps đã nhận MCP handshake thành công hay chưa. Quyền hiện chỉ được mô tả khái quát, chưa có danh mục chính xác các tool MCP đang cung cấp, và Owner chưa có gợi ý cụ thể để hỏi agent về vận hành trạm.

**Outcome** — Trong trang AI Agents:

- Hiển thị trạng thái chưa có kết nối được xác nhận hoặc lần MCP initialize thành công gần nhất, kèm thời gian.
- Chỉ ghi nhận thành công sau khi backend nhận yêu cầu MCP initialize đã xác thực và trả kết quả thành công (HTTP 200, phản hồi có `result`, không có `error`); đăng nhập OAuth riêng lẻ không được tính.
- Ghi nhận theo Owner đã xác thực, không đọc hay hiển thị token, prompt, hoặc trạng thái lưu trên máy chạy Codex/Claude.
- Gọi trạng thái từ console chỉ trả về dữ liệu của Owner hiện đăng nhập; trạng thái của Owner khác không thể truy cập.
- Hiển thị catalog tool và prompt do chính backend đăng ký, không viết cứng danh sách ở console. Tool hiện có: `get_owner_operations_summary`, `list_owner_stations`, `get_owner_station_detail`, `list_owner_equipment_attention`, `get_owner_activity`. Prompt hiện có: `daily_operations_briefing`, `station_maintenance_review`.
- Tool nhận tham số tùy chọn trong giới hạn cố định: kỳ `7d`/`30d`, trang (20 mục mỗi trang, tối đa 50 trang) và mã trạm. Mã trạm được đối chiếu trong danh sách trạm của chính Owner đang đăng nhập; mã không thuộc Owner trả lỗi không tìm thấy, không lộ trạm của Owner khác.
- Nêu rõ quyền chỉ đọc, dữ liệu thuộc Owner hiện đăng nhập, giới hạn số kết quả, dữ liệu không cung cấp, và trạng thái thiết bị là dữ liệu đã lưu chứ không phải heartbeat trực tiếp.
- Hướng dẫn kết nối theo từng bước cho từng agent (Claude Code, Codex), câu hỏi mẫu tự điền mã trạm của Owner, và mục xử lý lỗi thường gặp.

**Constraints** — Giữ nguyên luồng OAuth, audience, scope `chargeops:mcp:read`, kiểm tra role `OWNER`, rate limit và các quyền hiện có. Backend dùng MCP HTTP `STATELESS`; vì vậy chỉ lưu mốc thời gian initialize thành công gần nhất làm bằng chứng đã kết nối, không tuyên bố có phiên MCP đang hoạt động. Chỉ ghi nhận định danh Owner đã xác thực và thời gian (bảng `owner_mcp_connection`, một dòng mỗi Owner); không lưu bearer token, payload JSON-RPC, prompt, IP, dữ liệu trạm hay nội dung tool response. Việc ghi nhận không được làm đổi hoặc làm hỏng phản hồi MCP. Mọi tool vẫn chỉ đọc (`readOnlyHint`, không `destructiveHint`) và không trả ID nội bộ, ticket, license, dữ liệu khách hàng. Catalog hiển thị ở console phải sinh từ annotation của lớp tool đã đăng ký. Không thêm nhà cung cấp AI, quyền ghi, công cụ điều khiển trạm hay thay đổi Keycloak.

**Interfaces** — `GET /api/.../owner/ai-agents/catalog` (tên tool, prompt, tham số, `readOnly`; không có dữ liệu Owner) và `GET /api/.../owner/ai-agents/connection` (`lastInitializedAt` hoặc `null`). Cả hai chỉ cho role `OWNER`, `Cache-Control: no-store`.

**Out of scope** — Theo dõi online liên tục hoặc nhiều thiết bị/client riêng biệt; phân biệt Codex với Claude chỉ dựa trên OAuth client ID dùng chung; lưu lịch sử initialize; gọi tool tự động; tool ghi hoặc điều khiển trạm (cần intent riêng); tool doanh thu (chưa có dữ liệu ở `OwnerDashboardService`); thay đổi chính sách truy cập MCP.

**Verification status** — Đã chạy local: test đơn vị cho tool, catalog, filter ghi nhận initialize, cấu hình bảo mật MCP và khởi động toàn bộ ứng dụng; typecheck frontend và xem giao diện trên dữ liệu mock (desktop, mobile). Chưa kiểm chứng: migration `V72` và câu upsert trên Postgres thật (test dùng H2 không chạy Flyway, test Postgres đang bị bỏ qua); luồng thật từ Claude Code/Codex qua Keycloak; cú pháp lệnh prompt `/mcp__chargeops__<tên>` trên Claude Code; hành vi của filter với phản hồi SSE giữ luồng mở lâu.

**Open questions** —
- Có cần cảnh báo Owner khi mốc kết nối quá cũ (ví dụ sau 30 ngày) không?
- Doanh thu có nên mở cho agent qua tool riêng sau khi bổ sung truy vấn ở tầng service không?
