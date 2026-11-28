# Bộ văn bản nghiệp vụ ChargeOps

`seed-legal-documents.sql` là nguồn nội dung seed chỉnh sửa được, nằm ngoài
`classpath:db/migration`. Flyway chỉ tạo cấu trúc bảng bằng V25; ứng dụng không
tự chạy script này khi khởi động. V25 được tách khi chưa chạy trên database nào
theo xác nhận của chủ dự án. Sau khi V25 đã chạy, giữ nguyên file migration.

## legal-2026-11-28-r1 — bản viết lại dễ đọc (28/11/2026)

20 tài liệu chính cho tài xế, chủ trạm và nhân viên (10 VI + 10 EN) được viết lại
bằng ngôn ngữ thường, bỏ mã luật nội bộ, bỏ mục "Căn cứ nghiệp vụ", dùng đúng tên
nút/trang trên ứng dụng và chỉ nêu điều hệ thống thật sự làm.

- **Nguồn duy nhất:** `legal-copy/legal-2026-11-28-r1/{vi,en}/*.md` + `manifest.json`.
- **Sinh file:** `node scripts/legal/build-legal-copy.mjs` tạo
  `V73__publish_plain_language_legal_copy.sql`, cập nhật các câu lệnh tương ứng trong
  `seed-legal-documents.sql` và `legal-copy/published-legal-copy.json`.
  `--check` báo lỗi nếu file sinh ra lệch nguồn. Không sửa tay ba file này.
- **DB đã có dữ liệu:** Flyway V73 tự chạy khi backend khởi động (launcher demo build lại
  backend mỗi lần chạy). V73 chỉ ghi đè hàng còn khớp ảnh chụp 28/11/2026; hàng Admin đã
  sửa được giữ nguyên và báo `WARNING` trong log. `owner-payout-and-adjustment-policy`
  (trùng nguyên văn với tài liệu sổ đối soát, tên gợi ý tính năng chi trả không tồn tại)
  bị ẩn, không xóa.
- **DB mới:** V73 không có gì để sửa; chạy seed một lần như bên dưới (32 tài liệu).
- **Kiểm tra:** `launchers/demo/start.bat` gọi `launchers/demo/verify-legal-copy.ps1` sau khi
  stack chạy, so phiên bản API trả về với `published-legal-copy.json` (chỉ cảnh báo).
- Frontend lấy cùng nội dung bằng `node scripts/sync-legal-copy.mjs` trong `chargeops-frontend`.
- Muốn sửa tiếp: tạo thư mục phiên bản mới (`legal-YYYY-MM-DD-rN`) với `manifest.json` có
  `migration` mới, `baselineLabel` và `baseline` lấy từ `published-legal-copy.json` của bản trước.
  Script mặc định chọn thư mục mới nhất và **từ chối ghi đè migration đã có** (checksum Flyway);
  chỉ dùng `--rewrite-migration` khi migration chưa chạy ở DB nào.

### legal-2026-11-28-r2 (V74)

Chỉ sửa chính sách quyền riêng tư (VI + EN): bổ sung Vercel (trang chargeops.online), Google
Fonts (console tải phông), Dify Cloud cho trợ lý AI của chủ trạm (câu hỏi + mã người dùng nội bộ,
lịch sử hội thoại, nhà cung cấp mô hình AI) và ứng dụng AI bên ngoài chủ trạm tự kết nối qua MCP.
18 tài liệu còn lại chỉ đổi nhãn phiên bản để cả bộ dùng một phiên bản. Đã thử trên PostgreSQL 16
tạm: DB đang ở r1 → 20 hàng lên r2, seed sau đó không đổi gì; DB bkg067 → V73 rồi V74 lên r2;
DB mới → V73/V74 bỏ qua, seed tạo 32 hàng; md5 khớp JSON.

Kiểm chứng trên PostgreSQL 16 tạm (bản sao bảng `legal_documents` từ DB demo):
DB có sẵn → 20 hàng được viết lại, 1 bản trùng bị ẩn, chạy seed sau đó không đổi gì,
chạy lại V73 không đổi gì; hàng bị sửa tay được giữ kèm cảnh báo; DB mới → V73 bỏ qua,
seed tạo 32 hàng; md5 nội dung trong DB khớp JSON đã công bố.

### Đồng bộ kho tri thức Dify (chatbot)

`node scripts/legal/sync-dify-knowledge.mjs` cho kho tri thức Dify chứa đúng bộ văn bản đang công bố
(20 file trong thư mục phiên bản mới nhất). Mặc định chỉ in kế hoạch; thêm `--apply` để thực hiện:
tài liệu trùng tên được tải nội dung mới, file còn thiếu được tạo, mọi tài liệu khác đang bật bị
**tắt** (không xóa, bật lại được trên Dify). `--keep "<tên>"` giữ một tài liệu ngoài bộ, `--force` tải
lại cả tài liệu không đổi. Cần `DIFY_DATASET_API_KEY` (khóa API Knowledge, không phải khóa app chat) và
`DIFY_DATASET_ID` (ID trong URL `/datasets/<id>/documents`) qua biến môi trường, `.env.demo` hoặc `.env`.
md5 đã tải lưu ở `legal-copy/.dify-sync-state.json` (gitignored) để lần sau bỏ qua file không đổi.
Ngày 28/11/2026: 20 tài liệu r2 được cập nhật, 14 tài liệu bkg067/handbook cũ bị tắt.

## Chạy script

1. Cho backend/Flyway áp dụng V25 trên database cần dùng.
2. Mở `scripts/sql/seed-legal-documents.sql` bằng UTF-8, đọc nội dung cần công bố.
3. Chạy **toàn bộ file** trong một SQL editor/session mới của PostgreSQL, hoặc
   dùng lệnh sau từ thư mục gốc backend (thay host, user và database phù hợp):

```powershell
psql -X -h localhost -p 5432 -U postgres -d chargeops -v ON_ERROR_STOP=1 -f scripts/sql/seed-legal-documents.sql
```

Script tự mở transaction và commit khi mọi câu lệnh thành công. Nếu SQL editor
dừng giữa chừng vì lỗi, chạy `ROLLBACK;` rồi sửa nguyên nhân và chạy lại toàn bộ.
Không chạy các câu lệnh riêng lẻ. Script không đổi `system_configs`, không sửa
`flyway_schema_history` và không thực hiện Flyway repair.

## Hành vi khi chạy lại

- Upsert theo `slug`: cập nhật các trường nội dung, loại, đối tượng, phiên bản,
  ngôn ngữ của 23 tài liệu trong danh mục. **Nội dung đã sửa qua Admin ở cùng
  slug sẽ bị ghi đè bằng nội dung trong script.**
- Không tạo trùng slug; không thay ID, thời điểm/người tạo, ngày hiệu lực,
  trạng thái `is_active` hoặc `deleted_at` của bản ghi đã có.
- Bản ghi mới được tạo ở trạng thái active, có hiệu lực tại lúc chạy. Bản ghi
  cũ đang ẩn hoặc xóa mềm không được tự khôi phục.
- Không xóa tài liệu ngoài danh mục. Khi nội dung không đổi, không thay
  `updated_at`; khi cập nhật, `updated_by = NULL` biểu thị thao tác hệ thống.
- Kết quả trả số tài liệu, số bản ghi thêm/sửa và trạng thái công bố để kiểm tra.
  Ghi dữ liệu được khóa trong transaction; đọc vẫn được phép. Nếu không lấy
  được khóa trong 10 giây, script báo lỗi để chạy lại khi phù hợp.

## Danh mục hiện hành 23 tài liệu (17 VI + 6 EN)

| Slug | Nội dung | Đối tượng |
|---|---|---|
| terms-of-service | Điều khoản dịch vụ | ALL |
| privacy-policy | Dữ liệu và quyền riêng tư | ALL |
| station-owner-license-agreement | Thỏa thuận thuê bao chủ trạm | OWNER |
| operational-regulations | Quy chế vận hành chung | ALL |
| booking-time-and-availability | Thời gian đặt và lịch khả dụng | ALL |
| time-package-pricing-policy | Công thức, giá ước tính và giá đã chốt | ALL |
| cancellation-and-refund-policy | Hủy, ân hạn và hoàn tiền | ALL |
| qr-check-in-and-no-show-policy | QR, đến muộn, vắng mặt | ALL |
| payment-reconciliation-policy | Thu tiền, thiếu/thừa/đến muộn | ALL |
| payment-reconciliation-policy-en | Booking and payment (English) | ALL |
| cancellation-and-refund-policy-en | Cancellation and refunds (English) | ALL |
| station-incident-and-support-policy | Ticket, lỗi trạm, tranh chấp | ALL |
| qr-check-in-and-no-show-policy-en | Check-in and no-show (English) | ALL |
| station-incident-and-support-policy-en | Station failure/responsibility (English) | ALL |
| refund-attempts-and-owner-ledger-policy | Nghĩa vụ hoàn, retry và sổ Owner | ALL |
| refund-attempts-and-owner-ledger-policy-en | Refund attempts and Owner ledger (English) | ALL |
| booking-faq-and-glossary | FAQ và thuật ngữ Booking | ALL |
| booking-faq-and-glossary-en | Booking FAQ and glossary (English) | ALL |
| station-discovery-and-eligibility-policy | Điều kiện tìm kiếm và đặt chỗ | ALL |
| license-lifecycle-and-renewal-policy | Hiệu lực, gia hạn và đình chỉ | OWNER |
| station-staff-access-policy | Phân công và quyền nhân viên | OWNER |
| station-equipment-operation-policy | Trụ/cổng, công suất và bảo trì | OWNER |
| owner-payout-and-adjustment-policy | Sổ đối soát/hoàn Simulator; giữ slug cũ, không payout | OWNER |

## BKG-067 — Hoàn tất nội dung 09/10/2026

Đủ 6 chủ đề/12 nguồn Published. Bốn body pilot giữ revision
`bkg067-2026-10-08-r1`; tám body mới dùng `bkg067-2026-10-09-r1`,
VI/EN cùng rule IDs và baseline. Check-in/incident VI dùng slug cũ; EN có slug
riêng. Refund/FAQ thêm cặp slug VI/EN. Slug Owner payout cũ giữ ổn định,
đồng bộ body ledger mới và audience OWNER; không cung cấp payout.

Web legal mock có cùng 23 body seed; mobile terms fallback VI/EN đã đồng bộ
quy tắc, legal service chỉ nhận payload đúng locale. DB chưa có English
terms/privacy; ứng dụng dùng fallback tương ứng khi thiếu slug hoặc locale.
Không đổi schema UNIQUE(slug), không seed system_configs hoặc policy_chunks.

**Kiểm chứng PostgreSQL 17 tạm PASS:** 23 hàng (17 VI + 6 EN), replay không
đổi dữ liệu/audit, giữ ID/creation/effective/inactive/deleted khi ghi đè Admin
edit, không chạm hàng ngoài catalog. Server tạm đã dừng. **Chưa áp seed lên DB
ứng dụng/chưa đọc publication API live.** Review và backup Admin edits trước
chạy; không suy trạng thái Published trong Vault là legal active trên DB.

Checkpoint và giới hạn: Vault
`Booking/66-bkg-067-policy-content-completion.vi.md`. Người dùng tự phụ trách
Dify integration; các script RAG pilot không tự gửi corpus mở rộng.

## Lịch sử BKG-067 — pilot song ngữ 08/10/2026

Nguồn chuẩn hai chủ đề thanh toán/hủy nằm trong
`docs/ChargeOps/Knowledge/Published/`: mỗi chủ đề có bản `.vi.md` và
`-en-version.md`, cùng `doc_id`, revision `bkg067-2026-10-08-r1` và mã luật.
Hai body VI hiện có cùng hai body EN mới trong seed được đồng bộ từ các file
này, bỏ YAML frontmatter và đổi wikilink thành nhãn văn bản để legal UI đọc được.
Khi đổi nguồn, cập nhật cả hai locale và body seed trong cùng thay đổi; không
import toàn bộ seed SQL vào Dify. Đây là đồng bộ biên tập, chưa có generator.

`version` của pilot là revision nội dung, không phải `policyVersion` mà server
trả để gửi `acceptedPolicyVersion`. Những tài liệu chưa cập nhật vẫn giữ 4.9.0.
Seed sửa thêm copy tài chính cũ ở terms, quy chế vận hành, incident/support,
staff access và slug Owner payout: Owner nhận trách nhiệm/thử lại khi đủ quyền,
Staff chỉ bằng chứng, Admin tài chính trong exact escalated case; hiện tại chỉ
Simulator, không payout hoặc ví rút tiền. Slug Owner cũ được giữ để tránh gãy link.

**Đã kiểm tra trên PostgreSQL 17 tạm:** 17 hàng (15 VI + 2 EN); bốn body pilot
có revision đúng; replay không đổi hàng/audit; Admin edit được seed ghi đè nhưng
giữ ID, audit tạo, ngày hiệu lực, inactive/soft-delete; hàng ngoài catalog giữ
nguyên. Server test đã dừng. **Chưa chạy lên DB ứng dụng.** Khi công bố vào DB,
kiểm tra active/effective/deleted riêng từng locale; chạy seed không tự bật lại
EN đã ẩn. Evidence đầy đủ trong Vault `Booking/62-bkg-067-bilingual-knowledge-pilot-checkpoint.vi.md`.

Các chuyên đề vận hành dùng `OPERATIONAL_REGULATION`; tài liệu vòng đời license
dùng `LICENSE_AGREEMENT`. Giữ `OWNER` theo enum Java hiện tại. `doc_type` là nhóm
tài liệu, không phải định danh: nhiều tài liệu được dùng chung loại, phiên bản
và ngôn ngữ. V25 giữ UNIQUE(slug), bỏ ràng buộc cũ trên type/version/locale.
Không cần thêm enum hoặc sửa API để đọc danh mục này.

## Căn cứ và cách cập nhật

Mỗi tài liệu có mục **Căn cứ nghiệp vụ**; comment `-- Source:` ghi đường dẫn
Vault tương ứng và các mục đối chiếu. Nội dung được biên soạn theo chuyên đề,
không sao chép các kế hoạch code, dữ liệu fixture hoặc tài liệu superseded như
một cam kết tính năng đã chạy. Các phần Booking–Payment và template kiểm soát
license được ghi rõ phạm vi thiết kế.

Vault có chỗ diễn đạt khác nhau: tài liệu tổng quan phần cứng nói tổng công suất,
nhưng T17 và API chi tiết kiểm tra từng cổng với công suất trụ; danh mục theo T17.
Thiết kế Booking v4.9 cũng được ưu tiên trước các ghi chú QR tĩnh/no-show cũ.

Để sửa/bổ sung văn bản, chỉnh **script thủ công**, giữ slug ổn định, thêm mục nguồn
và cập nhật bảng danh mục này. Giữ các giá trị enum hợp lệ. `4.9.0` là phiên bản
nền nghiệp vụ; tài liệu BKG-067 đã sửa dùng revision biên tập riêng. Bảng hiện tại lưu một bản hiện hành cho mỗi slug, không
cung cấp lịch sử phiên bản bất biến. Nếu sửa quy tắc định lượng, phải đối chiếu
nguồn `system_configs` và policy thực thi; đổi câu chữ không tự thay đổi nghiệp vụ.

Script dừng nếu chưa có bảng hoặc còn ràng buộc type/version/locale cũ. Với môi
trường đã từng áp dụng một V25 khác, cần giữ nguyên bản migration đã chạy và tạo
migration cấu trúc mới; không sửa checksum để bỏ qua khác biệt.

## Kiểm chứng ngày 08/09/2026

Đã chạy V25 và script bằng PostgreSQL 17 trong cluster tạm độc lập:

- Thiếu bảng: script dừng trước khi ghi dữ liệu.
- V25 tạo bảng rỗng; chạy seed lần đầu tạo đủ 15 văn bản.
- Chạy lại không đổi bất kỳ dữ liệu, ID hoặc timestamp nào.
- Sửa nội dung rồi chạy lại: nội dung được đồng bộ, ID/người tạo/ngày hiệu lực
  và trạng thái ẩn/xóa mềm được giữ; không đụng tài liệu ngoài danh mục.
- Kiểm tra tĩnh: 15 slug duy nhất, enum hợp lệ qua ràng buộc staging, UTF-8,
  tiêu đề, phạm vi và căn cứ nghiệp vụ đầy đủ; mọi đường dẫn nguồn đều tồn tại.

Cluster tạm đã được dừng. Chưa chạy script trên database dự án hoặc kiểm tra
toàn bộ backend/API; các phép thử trên tập trung vào schema và dữ liệu SQL.
