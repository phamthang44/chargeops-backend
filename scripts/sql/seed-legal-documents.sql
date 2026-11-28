-- ChargeOps: manual legal/business catalog, UTF-8; not a Flyway migration.
-- legal-2026-11-28-r2: listed slugs are generated from legal-copy/legal-2026-11-28-r2/ by scripts/legal/build-legal-copy.mjs.
-- Apply V25 first. Execute the WHOLE file in a fresh session.
-- psql -X -v ON_ERROR_STOP=1 -d chargeops -f scripts/sql/seed-legal-documents.sql
-- Rerun deliberately overwrites editorial fields of the listed slugs.
-- Preserves IDs, creation audit, effective dates, inactive and soft-delete state.
-- Does not delete other documents, change system_configs or repair Flyway history.
-- New documents are active. Review the catalog before running on a shared DB.
-- Unchanged documents retain baseline 4.9.0. The bilingual pilot uses its editorial revision.
-- Canonical six-topic bilingual bodies: docs/ChargeOps/Knowledge/Published/.
-- Reviewed actor/Simulator drift against Booking #34/#37/#54/#55 on 2026-10-08.

BEGIN;
SET LOCAL client_encoding = 'UTF8';
SET LOCAL lock_timeout = '10s';
DO $preflight$
BEGIN
    IF to_regclass('legal_documents') IS NULL THEN
        RAISE EXCEPTION 'Missing legal_documents: apply Flyway V25 first.';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_constraint
               WHERE conrelid = 'legal_documents'::regclass
                 AND conname = 'uq_legal_docs_type_version_locale') THEN
        RAISE EXCEPTION 'The legacy type/version/locale constraint blocks the catalog. Apply the schema-only V25 on a fresh database; use a new schema migration if an older V25 was already applied.';
    END IF;
END
$preflight$;

-- Serialize catalog/admin writes while allowing reads. Commit all or nothing.
LOCK TABLE legal_documents IN SHARE ROW EXCLUSIVE MODE;
CREATE TEMP TABLE chargeops_legal_seed (
    slug varchar(100) PRIMARY KEY,
    doc_type varchar(50) NOT NULL,
    target_audience varchar(30) NOT NULL,
    title varchar(255) NOT NULL,
    eyebrow varchar(100),
    summary text NOT NULL,
    content text NOT NULL,
    version varchar(30) NOT NULL,
    locale varchar(10) NOT NULL,
    CHECK (doc_type IN ('TERMS_OF_SERVICE','PRIVACY_POLICY','LICENSE_AGREEMENT','OPERATIONAL_REGULATION')),
    CHECK (target_audience IN ('ALL','DRIVER','OWNER'))
) ON COMMIT DROP;

-- Role source: docs/ChargeOps/glossary-and-business-rules-ssot.md | BR-ACC-01 supersession
-- Role implementation: docs/ChargeOps/Station/staff-operations-backend-rebaseline-2026-10-05.vi.md
-- Source: docs/ChargeOps/Booking/01-backend-design.md
-- Source: docs/ChargeOps/Booking/06-bkg-002-system-config-and-booking-policy.md
INSERT INTO chargeops_legal_seed VALUES (
'terms-of-service',
'TERMS_OF_SERVICE',
'ALL',
'Điều khoản dịch vụ',
'ChargeOps · Tài xế',
'Quy định khi tài xế dùng ChargeOps: đặt chỗ, thanh toán, hủy và hoàn tiền, check-in bằng mã QR và báo sự cố.',
$document$# Điều khoản dịch vụ ChargeOps

> **Bản demo đồ án tốt nghiệp.** ChargeOps là sản phẩm đồ án, không phải dịch vụ thương mại. Thanh toán và hoàn tiền chạy trên môi trường thử nghiệm, nên không có tiền thật bị trừ hay chuyển đi. Trạng thái trụ sạc và phiên sạc cũng là mô phỏng.

Khi tạo tài khoản và dùng ứng dụng ChargeOps, bạn đồng ý với các điều khoản dưới đây. Văn bản này viết cho tài xế. Chủ trạm có thỏa thuận riêng là "Thỏa thuận cấp phép & vận hành trạm sạc".

## Tóm tắt nhanh

- Đặt trước ít nhất **60 phút**, cho hôm nay hoặc ngày mai.
- Sau khi bấm đặt, bạn có **10 phút** để thanh toán. Quá hạn thì lượt đặt tự hết hạn.
- Đổi ý: hủy trong **10 phút đầu sau khi thanh toán thành công** (và trước giờ bắt đầu) thì được hoàn **100%**. Sau mốc đó, hủy không được hoàn tiền.
- Quét mã QR để check-in **chậm nhất 15 phút trước giờ kết thúc**. Không check-in kịp thì lượt đặt bị hủy do vắng mặt và không được hoàn tiền.
- Trạm gặp sự cố đã được xác nhận: bạn được hoàn **100% giá gói**.

## 1. Tài khoản

1. Bạn đăng ký bằng email và mật khẩu, hoặc bằng tài khoản Google nếu trang đăng nhập có lựa chọn này. Họ tên, số điện thoại và ảnh đại diện bổ sung trong Hồ sơ sau khi đăng nhập.
2. Giữ bí mật mật khẩu và không cho người khác dùng tài khoản của bạn. Mọi lượt đặt và thanh toán từ tài khoản của bạn được xem là do bạn thực hiện.
3. Nếu thấy đăng nhập hoặc giao dịch lạ, hãy đổi mật khẩu và gửi phiếu hỗ trợ loại "Tài khoản".
4. Quản trị viên ChargeOps có thể tạm khóa tài khoản dùng để gian lận, giả mạo giao dịch, lách kiểm tra check-in hoặc gây hại cho trạm. Lý do khóa được ghi lại trong hệ thống.

## 2. Đặt chỗ

1. Bạn chọn trạm, cổng sạc, ngày (hôm nay hoặc ngày mai), giờ bắt đầu và thời lượng.
2. Giờ bắt đầu phải cách hiện tại ít nhất 60 phút và rơi vào mốc tròn 30 phút (10:00, 10:30, 11:00…). Ví dụ: lúc 09:10, giờ sớm nhất bạn đặt được là 10:30.
3. Thời lượng tối thiểu 30 phút và tăng theo bước 30 phút. Mức tối đa hiện ra khi bạn chọn giờ. Toàn bộ thời gian sạc phải nằm trong giờ mở cửa của trạm. Phiên có thể kéo qua nửa đêm nếu trạm vẫn mở.
4. Hãy chọn cổng có loại đầu sạc hợp với xe của bạn (CCS2, CHAdeMO, Type 2 hoặc GB/T). Hệ thống không kiểm tra xe của bạn, nên chọn nhầm loại đầu sạc không được tính là sự cố trạm.
5. Bạn có thể đặt nhiều cổng trùng giờ. Ứng dụng sẽ cảnh báo nhưng không chặn. Mỗi lượt đặt được tính tiền và xử lý riêng.
6. Số cổng trống và trạng thái "đang mở" trên danh sách trạm chỉ đúng tại lúc bạn xem. Cổng chỉ được giữ cho bạn khi lượt đặt được tạo thành công.

## 3. Giá và thanh toán

1. Bạn trả trước toàn bộ **giá gói thời gian**. Không đặt cọc, không tính lại theo số kWh thực nhận, không có phí dịch vụ hay hoa hồng.
2. Giá gói được ước tính từ công suất cổng, thời lượng và biểu giá theo khung giờ do chủ trạm đặt. Nếu phiên đi qua nhiều khung giá, mỗi phần được tính theo giá của khung đó rồi cộng lại.
3. Lượng điện ước tính chỉ dùng để tính giá. Xe của bạn có thể nhận ít hơn, tùy xe và mức pin, nhưng giá gói không đổi theo lượng điện thực nhận.
4. Giá trên màn hình chọn giờ là giá dự tính. Khi bạn bấm đặt, hệ thống tính lại. Nếu giá khác, bạn phải xem và đồng ý lại thì lượt đặt mới được tạo.
5. Lượt đặt mới ở trạng thái "Chờ xác nhận" và được giữ **10 phút kể từ lúc bạn bấm đặt**. Thanh toán lại không cộng thêm thời gian. Hết 10 phút mà thanh toán chưa được xác nhận, lượt đặt chuyển sang "Hết hạn giữ chỗ" và cổng được nhả cho người khác.
6. Lượt đặt chỉ chắc chắn được giữ khi ứng dụng hiện "Đã xác nhận". Trang báo thành công của cổng thanh toán, hay việc bạn quay lại ứng dụng, chưa đủ để kết luận.
7. Tiền đến trễ, thiếu, dư hoặc sai nội dung không tự kích hoạt lại lượt đặt đã hết hạn. Khoản đó được ghi nhận để đối soát riêng.
8. Giá đã chốt lúc đặt được giữ nguyên, kể cả khi chủ trạm đổi biểu giá sau đó.

## 4. Hủy do đổi ý và hoàn tiền

1. **Chưa thanh toán**: bạn có thể hủy lượt đặt đang "Chờ xác nhận" và không mất tiền, vì bạn chưa trả.
2. **Đã thanh toán**: bạn được hoàn **100% giá gói** nếu hệ thống nhận yêu cầu hủy trước mốc **đến sớm hơn** trong hai mốc sau:
   - 10 phút sau lúc thanh toán của bạn được xác nhận;
   - giờ bắt đầu đã đặt.
3. Từ mốc đó trở đi, bạn vẫn hủy được (để nhả cổng cho người khác) nhưng được hoàn **0%**. Nút hủy đóng lại khi hết hạn check-in.
4. Ví dụ: bạn bấm đặt lúc 08:50, thanh toán được xác nhận lúc 08:58, phiên bắt đầu lúc 11:00. Hạn thanh toán là 09:00. Hạn hủy được hoàn đủ là 09:08. Hủy lúc 09:07 được hoàn 100%. Từ 09:08 trở đi được hoàn 0%.
5. Mốc được tính theo lúc máy chủ nhận yêu cầu, không theo giờ trên điện thoại. Nếu số tiền hoàn thay đổi đúng lúc bạn bấm, lượt đặt **chưa bị hủy**: ứng dụng hiện số tiền mới để bạn xác nhận lại.
6. Không có mức hoàn 50% và không hoàn theo số phút chưa dùng. Rút sạc hoặc kết thúc sớm không làm giảm giá gói.
7. "Đã hủy" không có nghĩa là tiền đã về. Khoản hoàn có trạng thái riêng, bạn xem trong chi tiết lượt đặt.

## 5. Check-in và phiên sạc

1. Đến trạm, quét mã QR dán trên **đúng cổng đã đặt**, kiểm tra thông tin trên màn hình xem trước, rồi bấm xác nhận. Chỉ quét mã thôi thì chưa phải là đã check-in.
2. Bạn check-in được từ giờ bắt đầu đến **trước** mốc "giờ kết thúc trừ 15 phút". Ví dụ phiên 14:00–15:00: check-in từ 14:00 đến trước 14:45. Với phiên 30 phút 14:00–14:30, bạn chỉ có 15 phút đầu để check-in.
3. Không check-in kịp, lượt đặt chuyển sang "Đã hủy" với lý do vắng mặt và **không được hoàn tiền**, trừ khi sau đó xác nhận được là trạm gặp sự cố (mục 6).
4. Đến muộn không kéo dài phiên: giờ kết thúc giữ nguyên.
5. Phiên tự kết thúc đúng giờ kết thúc. Kết thúc sớm không được hoàn phần thời gian còn lại.
6. Sau khi check-in, bạn không thể hủy để lấy lại tiền. Nếu có sự cố trong phiên, hãy báo theo mục 6.
7. Mã check-in có thời hạn. Nếu mã đã hết hạn hoặc đã được dùng, hãy quét lại mã của đúng cổng. Không dùng mã của cổng khác và không chia sẻ mã để lách kiểm tra.

## 6. Khi trạm gặp sự cố

1. Nếu cổng không hoạt động, trạm đóng cửa trong giờ đã đặt, hoặc phiên bị ngắt do thiết bị, hãy vào "Hỗ trợ & Báo sự cố" và gửi phiếu loại "Sự cố sạc pin" cho lượt đặt đó. Đừng dùng hủy do đổi ý, vì khi đó bạn chỉ được hoàn theo mục 4.
2. Nhân viên trạm ghi nhận tình trạng kỹ thuật. Chủ trạm quyết định đây có phải lỗi trạm hay không.
3. Bạn có thể yêu cầu Quản trị viên ChargeOps xem xét khi trạm chưa trả lời sau **24 giờ** kể từ tin nhắn gần nhất của bạn, hoặc khi trạm kết luận không phải lỗi thiết bị mà bạn không đồng ý. Quản trị viên có thể xác định bạn được hoàn tiền, kể cả khi chủ trạm không đồng ý.
4. Khi lỗi trạm được xác nhận, bạn được hoàn **100% giá gói**, kể cả khi sự cố xảy ra giữa phiên hoặc lượt đặt đã bị tính vắng mặt. Mỗi lượt đặt được hoàn tối đa một lần giá gói.
5. Phiếu hỗ trợ đã đóng không có nghĩa là tiền đã được hoàn. Hãy xem trạng thái khoản hoàn trong chi tiết lượt đặt.

## 7. Hỗ trợ

1. Mọi yêu cầu về sự cố, đặt chỗ, thanh toán, tài khoản hoặc dữ liệu cá nhân, bạn gửi qua "Hỗ trợ & Báo sự cố" trong ứng dụng.
2. Bạn theo dõi tiến độ và trao đổi trong "Phiếu hỗ trợ của tôi".

## 8. Thay đổi điều khoản

1. Phiên bản và ngày cập nhật hiện ở đầu văn bản này.
2. Lượt đặt đã tạo giữ nguyên giá, các mốc thời gian và mức hoàn đã chốt lúc đặt. Điều khoản mới chỉ áp dụng cho lượt đặt tạo sau đó.$document$,
'legal-2026-11-28-r2','vi');

-- English translation of terms-of-service; shares the revision with the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'terms-of-service-en',
'TERMS_OF_SERVICE',
'ALL',
'Terms of Service',
'ChargeOps · Drivers',
'Rules for drivers using ChargeOps: booking, payment, cancellation and refunds, QR check-in and reporting incidents.',
$document$# ChargeOps Terms of Service

> **Final-year project demo.** ChargeOps is a student project, not a commercial service. Payments and refunds run in a test environment, so no real money is charged or transferred. Charger and charging-session states are also simulated.

By creating an account and using the ChargeOps app, you agree to the terms below. These terms are written for drivers. Station owners have a separate agreement: the "Station Owner License and Operation Agreement".

## Quick summary

- Book at least **60 minutes** ahead, for today or tomorrow.
- After you tap Book, you have **10 minutes** to pay. If you miss it, the booking expires.
- Change of mind: cancel within **the first 10 minutes after your payment is confirmed** (and before the start time) for a **100%** refund. After that, cancelling gives no refund.
- Scan the QR code to check in **no later than 15 minutes before the end time**. If you miss it, the booking is cancelled as a no-show with no refund.
- A confirmed station failure gets you a **100% refund of the package price**.

## 1. Your account

1. You sign up with an email address and password, or with a Google account when the sign-in page offers it. You add your name, phone number and profile photo in Profile after signing in.
2. Keep your password secret and do not let anyone else use your account. Bookings and payments made from your account are treated as yours.
3. If you notice an unfamiliar sign-in or transaction, change your password and send a support ticket in the "Account" category.
4. A ChargeOps administrator may suspend an account used for fraud, fake transactions, bypassing check-in or harming a station. The reason is recorded in the system.

## 2. Booking

1. You choose a station, a connector, a date (today or tomorrow), a start time and a duration.
2. The start time must be at least 60 minutes from now and fall on a 30-minute mark (10:00, 10:30, 11:00…). Example: at 09:10, the earliest start you can book is 10:30.
3. The minimum duration is 30 minutes, in 30-minute steps. The maximum is shown when you pick a time. The whole session must fall within the station's opening hours; it may run past midnight if the station stays open.
4. Choose a connector type that fits your vehicle (CCS2, CHAdeMO, Type 2 or GB/T). The system does not check your vehicle, so choosing the wrong connector type is not a station failure.
5. You may book several connectors for overlapping times. The app warns you but does not block it. Each booking is charged and handled separately.
6. Free-connector counts and "open now" labels in the station list are only accurate when you view them. A connector is held for you only once your booking is created.

## 3. Price and payment

1. You prepay the full **time-package price**. There is no deposit, no settlement by measured kWh, and no service fee or commission.
2. The package price is estimated from the connector's power, the duration and the owner's time-of-use rates. If the session spans several rate periods, each part is priced at its own rate and the parts are added together.
3. The estimated energy is only used to set the price. Your vehicle may receive less, depending on the vehicle and battery level, but the package price does not change with the energy delivered.
4. The price on the time picker is an estimate. When you tap Book, the system recalculates it. If the price differs, you must review and accept it again before the booking is created.
5. A new booking shows "Pending" and is held for **10 minutes from when you tap Book**. Retrying payment does not add time. If payment is not confirmed within 10 minutes, the booking becomes "Hold expired" and the connector is released.
6. Your booking is only secured once the app shows "Confirmed". A payment provider's success page, or returning to the app, is not enough on its own.
7. Late, short, excess or mismatched payments do not reactivate an expired booking. They are recorded and reconciled separately.
8. The price fixed at booking stays the same, even if the owner changes rates later.

## 4. Change-of-mind cancellation and refunds

1. **Before payment**: you can cancel a booking that is "Pending" at no cost, because you have not paid.
2. **After payment**: you get a **100% refund of the package price** if the system receives your cancellation before the **earlier** of:
   - 10 minutes after your payment is confirmed;
   - the booked start time.
3. From that point on you can still cancel (to free the connector for others), but the refund is **0%**. Cancellation closes at the check-in deadline.
4. Example: you tap Book at 08:50, payment is confirmed at 08:58 and the session starts at 11:00. The payment deadline is 09:00. The full-refund deadline is 09:08. Cancelling at 09:07 refunds 100%; from 09:08 the refund is 0%.
5. Deadlines follow the time the server receives your request, not your phone's clock. If the refund amount changes while you tap, the booking is **not cancelled**: the app shows the new amount and asks you to confirm again.
6. There is no 50% refund and no refund for unused minutes. Unplugging or ending early does not reduce the package price.
7. "Cancelled" does not mean the money has arrived. The refund has its own status in the booking details.

## 5. Check-in and the charging session

1. At the station, scan the QR code on **the exact connector you booked**, check the details on the preview screen, then confirm. Scanning alone is not a check-in.
2. You can check in from the start time until **before** "end time minus 15 minutes". Example: for 14:00–15:00, check in from 14:00 until before 14:45. For a 30-minute session from 14:00 to 14:30, you only have the first 15 minutes.
3. If you miss check-in, the booking becomes "Cancelled" for a no-show and is **not refunded**, unless a station failure is confirmed later (section 6).
4. Arriving late does not extend your session; the end time stays the same.
5. The session ends automatically at the end time. Ending early does not refund the remaining time.
6. After check-in you cannot cancel to get your money back. If something goes wrong during the session, report it as described in section 6.
7. Check-in codes expire. If a code has expired or has already been used, scan the correct connector's code again. Do not use another connector's code or share codes to get around the checks.

## 6. When a station fails

1. If the connector does not work, the station is closed during your booked time, or the equipment cuts your session, open "Support & Tickets" and send a ticket in the "Charging Issue" category for that booking. Do not use change-of-mind cancellation, because that only refunds under section 4.
2. Station staff record the technical condition. The station owner decides whether it is a station failure.
3. You can ask a ChargeOps administrator to review the ticket if the station has not replied **24 hours** after your last message, or if the station concludes it was not an equipment fault and you disagree. The administrator may decide you are entitled to a refund even if the owner disagrees.
4. When a station failure is confirmed, you get a **100% refund of the package price**, even if the failure happened mid-session or the booking had already been marked as a no-show. Each booking is refunded at most once.
5. A closed support ticket does not mean the refund has been paid. Check the refund status in the booking details.

## 7. Support

1. Send any request about incidents, bookings, payments, your account or your personal data through "Support & Tickets" in the app.
2. Follow progress and reply in "My Support Tickets".

## 8. Changes to these terms

1. The version and update date are shown at the top of this document.
2. Existing bookings keep the price, deadlines and refund terms fixed when they were created. New terms apply only to bookings created afterwards.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Booking/08-legal-documents-ssot-and-pragmatic-search.md
-- Source: docs/ChargeOps/Booking/01-backend-design.md
INSERT INTO chargeops_legal_seed VALUES (
'privacy-policy',
'PRIVACY_POLICY',
'ALL',
'Chính sách bảo mật dữ liệu',
'ChargeOps · Dữ liệu cá nhân',
'ChargeOps thu dữ liệu gì, dùng để làm gì, ai được xem, chia sẻ với dịch vụ nào và bạn có quyền gì.',
$document$# Chính sách bảo mật dữ liệu ChargeOps

> **Bản demo đồ án tốt nghiệp.** ChargeOps là sản phẩm đồ án, không phải dịch vụ thương mại. Thanh toán chạy trên môi trường thử nghiệm và ChargeOps không thu số thẻ ngân hàng của bạn.

Chính sách này giải thích ChargeOps thu dữ liệu gì khi bạn dùng ứng dụng tài xế hoặc cổng quản lý, dùng để làm gì, ai được xem và bạn có những quyền gì. Bên chịu trách nhiệm về dữ liệu là nhóm phát triển đồ án ChargeOps. Bạn liên hệ với chúng tôi qua phiếu hỗ trợ trong ứng dụng.

## Tóm tắt nhanh

- Chúng tôi chỉ thu dữ liệu cần cho tài khoản, đặt chỗ, check-in và hỗ trợ.
- Không bán dữ liệu, không gắn quảng cáo hay công cụ theo dõi hành vi.
- Vị trí chỉ dùng để tìm trạm gần và chỉ đường, không lưu vào hồ sơ của bạn.
- Camera chỉ dùng để quét mã QR check-in và chụp ảnh đại diện khi bạn muốn.
- Họ tên, số điện thoại và ảnh đại diện bạn tự sửa trong Hồ sơ. Muốn xóa tài khoản, bạn gửi phiếu hỗ trợ loại "Tài khoản".

## 1. Dữ liệu chúng tôi thu

1. **Tài khoản**: email, họ tên, số điện thoại, vai trò (tài xế, chủ trạm, nhân viên trạm, quản trị viên) và trạng thái tài khoản.
2. **Mật khẩu**: do hệ thống đăng nhập Keycloak quản lý. Máy chủ ứng dụng ChargeOps không nhận và không lưu mật khẩu của bạn.
3. **Ảnh đại diện** (không bắt buộc): ảnh bạn chụp hoặc chọn từ thư viện ảnh.
4. **Đặt chỗ**: trạm, cổng sạc, khung giờ, giá đã chốt, lịch sử check-in và phiên sạc.
5. **Thanh toán và hoàn tiền**: số tiền, trạng thái, mã tham chiếu. Với chuyển khoản thử nghiệm, hệ thống lưu thông báo giao dịch mà cổng thanh toán gửi về (gồm nội dung chuyển khoản và dữ liệu gốc của thông báo) để đối soát.
6. **Phiếu hỗ trợ**: nội dung bạn gửi, trao đổi với trạm và kết luận xử lý.
7. **Vị trí** (khi bạn cho phép): tọa độ gửi kèm yêu cầu tìm trạm gần.
8. **Nhật ký kỹ thuật**: máy chủ ghi thời gian, địa chỉ IP và đường dẫn của yêu cầu để vận hành và tìm lỗi.
9. **Câu hỏi gửi trợ lý AI** (chỉ chủ trạm): nội dung câu hỏi và lịch sử hội thoại với trợ lý trong cổng quản lý.

## 2. Dùng dữ liệu để làm gì

- Đăng nhập và phân quyền theo vai trò.
- Tạo, thanh toán và hủy lượt đặt, tính tiền hoàn và đối soát.
- Gửi email thông báo về lượt đặt của bạn.
- Xử lý phiếu hỗ trợ và khiếu nại.
- Chúng tôi không dùng dữ liệu để quảng cáo và không bán dữ liệu cho bên nào.

## 3. Ai được xem dữ liệu của bạn

1. **Bạn**: lượt đặt, khoản hoàn và phiếu hỗ trợ của chính bạn.
2. **Chủ trạm**: lượt đặt, thanh toán và phiếu hỗ trợ tại trạm của họ, cùng thông tin cần để phục vụ bạn và xử lý khiếu nại.
3. **Nhân viên trạm**: chỉ dữ liệu vận hành và phiếu hỗ trợ của trạm được phân công. Nhân viên không thấy số tiền, doanh thu hay thông tin thanh toán.
4. **Quản trị viên ChargeOps**: dữ liệu cần cho quản trị, hỗ trợ và xử lý khiếu nại.
5. Quyền được máy chủ kiểm tra ở từng yêu cầu, không chỉ dựa vào việc giao diện ẩn đi.

## 4. Dịch vụ bên thứ ba

- **Keycloak** (ChargeOps tự vận hành): đăng nhập. Nếu bạn đăng nhập bằng Google, Google xử lý thông tin đăng nhập theo chính sách của Google.
- **Cloudflare**: chuyển tiếp kết nối tới máy chủ, phục vụ ứng dụng tài xế trên web và cổng quản lý.
- **Vercel**: lưu trữ và phục vụ trang giới thiệu chargeops.online.
- **Google Fonts**: cổng quản lý tải phông chữ từ Google, nên Google nhận địa chỉ IP của bạn khi bạn mở cổng quản lý.
- **ImageKit**: lưu ảnh đại diện.
- **Hostinger**: gửi email thông báo.
- **SePay** (môi trường thử nghiệm): xử lý chuyển khoản thử nghiệm, nhận số tiền và mã tham chiếu của giao dịch.
- **OpenStreetMap và CARTO**: cung cấp ảnh nền bản đồ. Họ nhận địa chỉ IP và khu vực bản đồ bạn đang xem.
- **Mapbox**: khi bạn bấm chỉ đường, vị trí hiện tại của bạn và vị trí trạm được gửi thẳng từ thiết bị tới Mapbox để tính đường đi.
- **Dify** (chỉ với trợ lý AI của chủ trạm): câu hỏi bạn gõ và một mã người dùng nội bộ (không gồm email hay họ tên) được gửi tới dịch vụ Dify Cloud. Dify lưu lịch sử hội thoại và chuyển câu hỏi tới nhà cung cấp mô hình AI để tạo câu trả lời. ChargeOps không gửi kèm dữ liệu đặt chỗ hay thanh toán của bạn theo câu hỏi. Đừng gõ thông tin cá nhân hoặc thông tin thanh toán vào trợ lý.
- **Ứng dụng AI bên ngoài do chủ trạm tự kết nối** (MCP): nếu chủ trạm cho phép một ứng dụng AI kết nối với tài khoản ChargeOps, ứng dụng đó được đọc dữ liệu vận hành của trạm theo quyền chủ trạm đã cấp, và xử lý dữ liệu theo chính sách của chính ứng dụng đó.

## 5. Vị trí và camera

1. Ứng dụng chỉ xin quyền vị trí khi bạn tìm trạm gần hoặc xem chỉ đường. Tọa độ không được lưu vào hồ sơ của bạn, nhưng có thể nằm tạm thời trong nhật ký kỹ thuật của máy chủ.
2. Khi quét mã QR check-in, chỉ nội dung của mã được gửi lên máy chủ, không gửi hình ảnh.
3. Camera cũng dùng để chụp ảnh đại diện, nếu bạn chọn chụp.
4. Bạn có thể tắt quyền vị trí và camera trong cài đặt thiết bị. Khi đó bạn vẫn tìm trạm trên danh sách hoặc bản đồ được, nhưng cần camera để quét mã check-in.

## 6. Bảo vệ dữ liệu

1. Kết nối giữa ứng dụng và máy chủ dùng HTTPS.
2. Máy chủ kiểm tra quyền truy cập theo vai trò và theo trạm được phân công.
3. Không hệ thống nào an toàn tuyệt đối. Nếu nghi ngờ tài khoản bị truy cập trái phép, hãy đổi mật khẩu và báo cho chúng tôi qua phiếu hỗ trợ.

## 7. Lưu trữ bao lâu

1. Dữ liệu được lưu trong thời gian tài khoản của bạn còn tồn tại.
2. Bản demo chưa có lịch tự động xóa dữ liệu cũ.
3. Lịch sử lượt đặt, thanh toán và hoàn tiền được giữ lại để đối soát và xử lý khiếu nại.

## 8. Quyền của bạn

1. Xem lượt đặt, khoản hoàn và phiếu hỗ trợ của mình trong ứng dụng.
2. Sửa họ tên, số điện thoại và ảnh đại diện trong Hồ sơ.
3. Đổi mật khẩu qua trang tài khoản đăng nhập, có liên kết trong Hồ sơ.
4. Yêu cầu xóa tài khoản bằng phiếu hỗ trợ loại "Tài khoản". Bản demo chưa có nút tự xóa và không xóa hẳn dữ liệu: Quản trị viên chuyển tài khoản sang trạng thái ngừng hoạt động, còn lịch sử lượt đặt, thanh toán và hoàn tiền vẫn được giữ để đối soát (mục 7).

## 9. Thay đổi chính sách

Phiên bản và ngày cập nhật hiện ở đầu văn bản này.$document$,
'legal-2026-11-28-r2','vi');

-- English translation of privacy-policy; shares the revision with the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'privacy-policy-en',
'PRIVACY_POLICY',
'ALL',
'Data Privacy Policy',
'ChargeOps · Personal data',
'What data ChargeOps collects, why, who can see it, which services receive it and what rights you have.',
$document$# ChargeOps Data Privacy Policy

> **Final-year project demo.** ChargeOps is a student project, not a commercial service. Payments run in a test environment and ChargeOps does not collect your bank card number.

This policy explains what data ChargeOps collects when you use the driver app or the management console, why we use it, who can see it and what rights you have. The ChargeOps project team is responsible for this data. You can contact us through a support ticket in the app.

## Quick summary

- We only collect what we need for accounts, bookings, check-in and support.
- We do not sell data and we do not use advertising or behaviour-tracking tools.
- Location is only used to find nearby stations and get directions; it is not saved to your profile.
- The camera is only used to scan check-in QR codes and, if you want, to take a profile photo.
- You can edit your name, phone number and profile photo yourself in Profile. To delete your account, send a support ticket in the "Account" category.

## 1. Data we collect

1. **Account**: email, name, phone number, role (driver, station owner, station staff, administrator) and account status.
2. **Password**: managed by the Keycloak sign-in system. The ChargeOps application server never receives or stores your password.
3. **Profile photo** (optional): a photo you take or pick from your gallery.
4. **Bookings**: station, connector, time range, fixed price, check-in and charging-session history.
5. **Payments and refunds**: amount, status and reference. For test bank transfers, the system stores the transaction notice sent by the payment provider (including the transfer description and the original notice data) for reconciliation.
6. **Support tickets**: what you send, the conversation with the station and the outcome.
7. **Location** (when you allow it): coordinates sent with a nearby-station search.
8. **Technical logs**: the server records the time, IP address and path of requests to operate the service and investigate errors.
9. **Questions to the AI assistant** (station owners only): what you ask and your conversation history with the assistant in the management console.

## 2. How we use data

- To sign you in and apply role-based permissions.
- To create, pay for and cancel bookings, calculate refunds and reconcile payments.
- To send you booking notification emails.
- To handle support tickets and complaints.
- We do not use data for advertising and we do not sell it to anyone.

## 3. Who can see your data

1. **You**: your own bookings, refunds and support tickets.
2. **Station owners**: bookings, payments and support tickets at their stations, plus the information needed to serve you and handle complaints.
3. **Station staff**: only operational data and support tickets for the stations they are assigned to. Staff cannot see amounts, revenue or payment details.
4. **ChargeOps administrators**: the data needed for administration, support and complaint handling.
5. The server checks permissions on every request; access does not rely on the screen hiding things.

## 4. Third-party services

- **Keycloak** (run by ChargeOps): sign-in. If you sign in with Google, Google handles your sign-in information under Google's own policy.
- **Cloudflare**: routes connections to our server and serves the Driver web app and the management console.
- **Vercel**: hosts and serves the chargeops.online website.
- **Google Fonts**: the management console loads its fonts from Google, so Google receives your IP address when you open the console.
- **ImageKit**: stores profile photos.
- **Hostinger**: sends notification emails.
- **SePay** (test environment): processes test bank transfers and receives the amount and reference of each test transaction.
- **OpenStreetMap and CARTO**: provide map tiles. They receive your IP address and the map area you are viewing.
- **Mapbox**: when you ask for directions, your current location and the station's location are sent directly from your device to Mapbox to calculate the route.
- **Dify** (station owners' AI assistant only): your question and an internal user ID (not your email or name) are sent to the Dify Cloud service. Dify keeps the conversation history and passes the question to an AI model provider to generate the answer. ChargeOps does not attach your booking or payment data to the question. Do not type personal or payment details into the assistant.
- **External AI apps that a station owner connects** (MCP): if a station owner authorises an AI app to connect to their ChargeOps account, that app can read the station's operational data within the permissions the owner granted, and handles it under that app's own policy.

## 5. Location and camera

1. The app only asks for location when you look for nearby stations or ask for directions. Coordinates are not saved to your profile, but they may appear temporarily in the server's technical logs.
2. When you scan a check-in QR code, only the code's content is sent to the server, never the image.
3. The camera is also used for your profile photo, if you choose to take one.
4. You can turn off location and camera permissions in your device settings. You can still find stations in the list or on the map, but you need the camera to scan a check-in code.

## 6. How we protect data

1. Connections between the app and the server use HTTPS.
2. The server checks access by role and by assigned station.
3. No system is completely secure. If you suspect someone has accessed your account, change your password and tell us through a support ticket.

## 7. How long we keep data

1. Data is kept while your account exists.
2. The demo has no automatic schedule for deleting old data.
3. Booking, payment and refund history is kept for reconciliation and complaint handling.

## 8. Your rights

1. View your bookings, refunds and support tickets in the app.
2. Edit your name, phone number and profile photo in Profile.
3. Change your password through the sign-in account page linked from Profile.
4. Ask for your account to be deleted with a support ticket in the "Account" category. The demo has no self-service delete button and does not permanently erase data: an administrator sets the account to inactive, and your booking, payment and refund history is kept for reconciliation (section 7).

## 9. Changes to this policy

The version and update date are shown at the top of this document.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/License/license-station-eligibility-policy.vi.md
-- Source: docs/ChargeOps/License/license-admin-backend-api-design.md
-- Role source: docs/ChargeOps/glossary-and-business-rules-ssot.md | BR-ACC-01 supersession
-- Role implementation: docs/ChargeOps/Station/staff-operations-backend-rebaseline-2026-10-05.vi.md
INSERT INTO chargeops_legal_seed VALUES (
'station-owner-license-agreement',
'LICENSE_AGREEMENT',
'OWNER',
'Thỏa thuận cấp phép & vận hành trạm sạc',
'ChargeOps · Chủ trạm',
'Điều kiện để trạm nhận đặt chỗ, phí license, trách nhiệm khi trạm gặp sự cố và cách đọc sổ đối soát.',
$document$# Thỏa thuận cấp phép & vận hành trạm sạc

> **Bản demo đồ án tốt nghiệp.** Phí license được thanh toán ngoài nền tảng. Thanh toán của tài xế và hoàn tiền chạy trên môi trường thử nghiệm, không có tiền thật. Bản demo không có chức năng chi trả doanh thu cho chủ trạm.

Đây là thỏa thuận giữa ChargeOps và **chủ trạm**. License là quyền dùng phần mềm ChargeOps cho **từng trạm** theo hình thức thuê bao. License không phải giấy phép kinh doanh và không chứng nhận thiết bị của bạn an toàn.

## Tóm tắt nhanh

- Mỗi trạm cần license còn hiệu lực thì mới hiện trong tìm kiếm và nhận đặt chỗ mới.
- Phí là 500.000 đ/trạm/tháng hoặc 5.000.000 đ/trạm/năm, thanh toán ngoài nền tảng. ChargeOps không lấy hoa hồng trên tiền sạc.
- License hết hạn không hủy các lượt đặt đã bán. Bạn vẫn phải phục vụ các lượt đó.
- Khi lỗi trạm được xác nhận, tài xế được hoàn 100% giá gói, và khoản hoàn được trừ vào sổ đối soát của trạm.
- Hãy trả lời phiếu hỗ trợ của tài xế trong 24 giờ. Quá hạn, tài xế có thể chuyển phiếu lên Quản trị viên ChargeOps.

## 1. Tư cách chủ trạm

1. Bạn là cá nhân hoặc tổ chức có quyền hợp pháp khai thác địa điểm và các trụ sạc mà bạn đăng ký trên ChargeOps.
2. Bạn tự chịu trách nhiệm về pháp lý địa điểm, an toàn điện, phòng cháy chữa cháy và các quy định kỹ thuật tại nơi đặt trạm.

## 2. Phí license

1. Gói tháng: 500.000 đ/trạm/tháng. Gói năm: 5.000.000 đ/trạm/năm.
2. Bạn thanh toán phí ngoài nền tảng. Quản trị viên ChargeOps ghi nhận kỳ license trên hệ thống, và bạn theo dõi kỳ đó ở trang "Giấy phép".
3. Kỳ tháng kéo dài đúng một tháng lịch, kỳ năm đúng một năm lịch, tính theo giờ Việt Nam. License hết hiệu lực đúng thời điểm hết hạn ghi trên kỳ.
4. Gia hạn tạo một kỳ mới nối tiếp kỳ hiện tại; kỳ cũ không bị sửa. Mỗi kỳ giữ nguyên gói và mức phí tại lúc tạo. Chi tiết xem "Quy định hiệu lực, gia hạn và đình chỉ thuê bao trạm".
5. Phí license tách hẳn khỏi tiền sạc của tài xế. ChargeOps không thu hoa hồng hay phí trên mỗi lượt đặt.

## 3. Khi nào trạm nhận đặt chỗ mới

Trạm chỉ hiện trong tìm kiếm và nhận đặt chỗ mới khi đủ tất cả các điều kiện sau:

- trạm đã được duyệt và đang hoạt động;
- license còn hiệu lực, tức là đã đến ngày bắt đầu và chưa đến lúc hết hạn;
- có ít nhất một trụ sạc đã kích hoạt với cổng sạc sẵn sàng;
- giờ mở cửa và biểu giá phủ toàn bộ khung giờ tài xế chọn, và cổng còn trống trong khung giờ đó.

## 4. Khi license hết hạn hoặc bị đình chỉ

1. Trạm ẩn khỏi tìm kiếm và ngừng nhận đặt chỗ mới. Bạn vẫn quản lý trạm và dữ liệu như bình thường.
2. Các lượt đặt đã xác nhận **không** bị hủy hay hoàn tự động, và bạn vẫn phải phục vụ. Phiên đang sạc tiếp tục bình thường. Lượt đặt đang chờ thanh toán vẫn thanh toán được trong 10 phút giữ chỗ.
3. Đình chỉ không làm dừng thời hạn: kỳ license vẫn chạy và hết hạn đúng ngày.
4. Nếu trạm không thể phục vụ các lượt đặt đã bán, hãy xử lý như một sự cố trạm (mục 7).

## 5. Giá và giờ hoạt động

1. Bạn đặt biểu giá theo kWh cho từng khung giờ, cùng giờ mở cửa, ở trang "Giá & giờ hoạt động".
2. Tài xế trả giá gói theo thời gian. Hệ thống lấy công suất cổng × số giờ × hệ số 0,62 để ra điện năng ước tính, nhân với đơn giá của khung giờ, rồi làm tròn đến 1.000 đ. Hệ số 0,62 là giả định của bản demo, chưa được hiệu chỉnh bằng dữ liệu thực tế.
3. Đổi biểu giá chỉ áp dụng cho lượt đặt mới. Lượt đã bán giữ nguyên giá.
4. ChargeOps không cộng thêm phí vào giá của bạn.

## 6. Thiết bị và mã QR

1. Giữ trụ và cổng sạc hoạt động tốt. Khi có trục trặc, cập nhật trạng thái ở trang "Trụ sạc" ngay để hệ thống ngừng bán giờ cho cổng đó.
2. Dán đúng mã QR của từng cổng và không hoán đổi mã giữa các cổng.
3. Trước khi bảo trì theo kế hoạch, hệ thống kiểm tra các lượt đặt đã bán ở cổng đó. Sự cố khẩn cấp được ghi nhận riêng, kèm lý do và danh sách lượt đặt bị ảnh hưởng.

## 7. Sự cố trạm và hoàn tiền

1. Tài xế báo sự cố bằng phiếu hỗ trợ. Bạn xem phiếu ở trang "Hỗ trợ".
2. Nhân viên trạm có thể ghi nhận tình trạng kỹ thuật, nhưng **quyết định có phải lỗi trạm hay không là của bạn**.
3. Hãy trả lời trong **24 giờ** kể từ tin nhắn gần nhất của tài xế. Quá hạn, hoặc khi tài xế không đồng ý với kết luận "không phải lỗi trạm", tài xế có thể chuyển phiếu lên Quản trị viên ChargeOps. Sau khi phiếu được chuyển lên, bạn vẫn có thể nhận lỗi trạm.
4. Khi bạn nhận lỗi trạm, hoặc Quản trị viên xác định lỗi trạm trong phiếu đã chuyển lên (kể cả khi bạn không đồng ý), tài xế được hoàn **100% giá gói**. Điều này áp dụng cả khi sự cố xảy ra giữa phiên hoặc sau khi lượt đặt bị tính vắng mặt.
5. Mỗi lượt đặt được hoàn tối đa một lần giá gói. Khoản hoàn được trừ vào sổ đối soát của trạm.
6. Hệ thống tự thực hiện lần hoàn đầu tiên. Nếu lần đó thất bại, bạn bấm "Thử lại" ở trang "Tài chính & Hoàn tiền" khi hệ thống cho phép. Không có thử lại tự động.
7. Phiếu đã đóng không có nghĩa là tài xế đã được hoàn tiền.

## 8. Nhân viên trạm

1. Bạn mời nhân viên ở trang "Nhân viên" và giao trạm cụ thể. Nhân viên chỉ làm việc ở trạm được giao, trong thời gian phân công còn hiệu lực.
2. Nhân viên không thấy số tiền, doanh thu hay thông tin thanh toán. Nhân viên không quản lý license và không quyết định hay thử lại hoàn tiền.
3. Không đưa tài khoản chủ trạm cho nhân viên dùng. Chi tiết xem "Quy định nhân viên trạm: quyền và giới hạn".

## 9. Sổ đối soát không phải là ví

1. Trang "Tài chính & Hoàn tiền" hiển thị **Tổng thu ghi nhận** (tiền gói đã thu hợp lệ), **Đã hoàn trả** (khoản hoàn đã thành công), **Nghĩa vụ hoàn chờ** (khoản phải hoàn nhưng chưa xong) và **Thu ròng ghi nhận**, bằng tổng thu trừ đã hoàn trả.
2. Đây là sổ đối soát, không phải số dư rút được. Bản demo không có chi trả doanh thu cho chủ trạm.

## 10. Thay đổi thỏa thuận

1. Phiên bản và ngày cập nhật hiện ở đầu văn bản này.
2. Kỳ license và lượt đặt đã tạo giữ nguyên các điều kiện đã chốt lúc tạo.$document$,
'legal-2026-11-28-r2','vi');

-- English translation of station-owner-license-agreement; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'station-owner-license-agreement-en',
'LICENSE_AGREEMENT',
'OWNER',
'Station Owner License and Operation Agreement',
'ChargeOps · Station owners',
'When a station accepts bookings, license fees, responsibilities when a station fails, and how to read the ledger.',
$document$# Station Owner License and Operation Agreement

> **Final-year project demo.** License fees are paid outside the platform. Driver payments and refunds run in a test environment, with no real money. The demo has no revenue payout for station owners.

This is an agreement between ChargeOps and the **station owner**. A license is a subscription to use the ChargeOps software for **one station**. It is not a business permit and does not certify that your equipment is safe.

## Quick summary

- Each station needs a valid license to appear in search and accept new bookings.
- The fee is 500,000 VND per station per month or 5,000,000 VND per station per year, paid outside the platform. ChargeOps takes no commission on charging payments.
- An expired license does not cancel bookings already sold. You must still serve them.
- When a station failure is confirmed, the driver gets a 100% refund of the package price, and the refund is deducted in the station's reconciliation ledger.
- Reply to drivers' support tickets within 24 hours. After that, the driver can escalate the ticket to a ChargeOps administrator.

## 1. Eligibility

1. You are an individual or organisation with the legal right to operate the site and the chargers you register on ChargeOps.
2. You are responsible for the site's legal status, electrical safety, fire safety and local technical regulations.

## 2. License fees

1. Monthly plan: 500,000 VND per station per month. Annual plan: 5,000,000 VND per station per year.
2. You pay the fee outside the platform. A ChargeOps administrator records the license term in the system, and you can follow it on the "License" page.
3. A monthly term lasts exactly one calendar month and an annual term exactly one calendar year, in Vietnam time. The license stops being valid at the exact expiry time shown on the term.
4. A renewal creates a new term that follows the current one; the old term is not edited. Each term keeps the plan and fee from when it was created. See the "Station License Validity, Renewal, and Suspension Policy" for details.
5. License fees are completely separate from drivers' charging payments. ChargeOps charges no commission or per-booking fee.

## 3. When a station accepts new bookings

A station appears in search and accepts new bookings only when all of these are true:

- the station is approved and active;
- the license is valid, meaning it has started and has not yet expired;
- at least one charger is activated with a connector available;
- opening hours and rates cover the whole time range the driver picks, and the connector is free during that time.

## 4. When a license expires or is suspended

1. The station is hidden from search and stops accepting new bookings. You can still manage the station and its data as usual.
2. Confirmed bookings are **not** cancelled or refunded automatically, and you must still serve them. Sessions in progress continue. Bookings waiting for payment can still be paid within their 10-minute hold.
3. Suspension does not pause the term: the license keeps running and expires on schedule.
4. If the station cannot serve bookings already sold, handle it as a station failure (section 7).

## 5. Prices and opening hours

1. You set per-kWh rates for each time period, and the opening hours, on the "Pricing & Hours" page.
2. Drivers pay a time-package price. The system multiplies connector power × hours × a 0.62 factor to estimate energy, multiplies that by the rate for the period, then rounds to the nearest 1,000 VND. The 0.62 factor is a demo assumption that has not been calibrated against real data.
3. Rate changes apply only to new bookings. Bookings already sold keep their price.
4. ChargeOps adds no fee on top of your price.

## 6. Equipment and QR codes

1. Keep chargers and connectors in working order. When something goes wrong, update the status on the "Chargers" page straight away so the system stops selling time on that connector.
2. Put up the correct QR code for each connector and never swap codes between connectors.
3. Before planned maintenance, the system checks the bookings already sold on that connector. Emergencies are recorded separately, with a reason and the list of affected bookings.

## 7. Station failures and refunds

1. Drivers report incidents with support tickets. You see them on the "Support" page.
2. Station staff can record the technical condition, but **you decide whether it is a station failure**.
3. Reply within **24 hours** of the driver's last message. After that, or if the driver disagrees with a "not a station failure" conclusion, the driver can escalate the ticket to a ChargeOps administrator. You can still accept a station failure after escalation.
4. When you accept a station failure, or an administrator decides there was one in an escalated ticket (even if you disagree), the driver gets a **100% refund of the package price**. This applies even if the failure happened mid-session or after the booking was marked as a no-show.
5. Each booking is refunded at most once. The refund is deducted in the station's reconciliation ledger.
6. The system makes the first refund attempt automatically. If it fails, you can press "Retry" on the "Finance & Refunds" page when the system allows it. There are no automatic retries.
7. A closed ticket does not mean the driver has been refunded.

## 8. Station staff

1. You invite staff on the "Staff" page and assign them to specific stations. Staff only work at the stations they are assigned to, while the assignment is active.
2. Staff cannot see amounts, revenue or payment details. They do not manage licenses and do not decide or retry refunds.
3. Do not let staff use your owner account. See "Station Staff: Permissions and Limits" for details.

## 9. The ledger is not a wallet

1. The "Finance & Refunds" page shows **Gross recorded revenue** (package payments validly collected), **Total refunded** (successful refunds), **Pending obligations** (refunds owed but not finished) and **Net recorded revenue**, which is gross minus total refunded.
2. This is a reconciliation ledger, not a withdrawable balance. The demo has no revenue payout for station owners.

## 10. Changes to this agreement

1. The version and update date are shown at the top of this document.
2. Existing license terms and bookings keep the conditions fixed when they were created.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Booking/README.md
-- Source: docs/ChargeOps/Booking/01-backend-design.md
-- Source: docs/ChargeOps/Connector/chargepoint-connector-invariants-t17.md
INSERT INTO chargeops_legal_seed VALUES (
'operational-regulations',
'OPERATIONAL_REGULATION',
'ALL',
'Quy chế vận hành nền tảng sạc điện',
'ChargeOps Operational Regulations',
'Quy chế vận hành giao dịch sạc điện, cơ chế xử lý tranh chấp, quy định vắng mặt (no-show) và khóa cổng sạc đồng thời.',
$document$# Quy chế vận hành nền tảng sạc điện ChargeOps

> Phạm vi: Diễn giải nghiệp vụ theo ChargeOps Vault, đối chiếu 08/09/2026. Các luồng Booking–Payment được mô tả theo thiết kế v4.9; tài liệu không xác nhận mọi chức năng đã triển khai. Quyền thao tác và tham số từng giao dịch căn cứ dữ liệu hệ thống trả về.


Quy chế này quy định các nguyên tắc vận hành của ChargeOps, áp dụng cho tài xế, chủ trạm, nhân viên được phân công và quản trị viên trong phạm vi quyền tương ứng.

---

### 1. Cơ chế khóa tài nguyên đồng thời (Concurrency Locking)
1. Để đảm bảo không xảy ra tình trạng đặt trùng lặp (Double Booking) trên cùng một súng sạc, hệ thống áp dụng cơ chế khóa bi quan (**Pessimistic Locking**) ở tầng cơ sở dữ liệu khi xử lý yêu cầu tạo booking.
2. Các yêu cầu giữ chỗ trên **cùng một cổng sạc** được kiểm tra lịch dưới khóa để tránh chồng lấn; đây không phải cơ chế tuần tự hóa mọi giao dịch trên toàn nền tảng.

---

### 2. Quy trình giữ chỗ 10 phút chờ thanh toán
1. Ngay khi tài xế gửi yêu cầu đặt chỗ thành công, hệ thống lập tức khóa khung giờ đó và đặt booking ở trạng thái **PENDING**.
2. Tài xế có tối đa **10 phút** để thực hiện thanh toán. Một đồng hồ đếm ngược được kích hoạt từ thời điểm tạo.
3. Khi đến hạn 10 phút mà hệ thống chưa xác nhận thanh toán hợp lệ, đặt chỗ hết hạn (**EXPIRED**) và không còn giữ khung giờ. Thanh toán đến muộn được đối soát riêng. Thời hạn này khác với ân hạn hủy tính từ lúc xác nhận thanh toán.

---

### 3. Cửa sổ Check-in & Quy định tài xế vắng mặt (No-show)
1. Tài xế phải hoàn tất xác nhận check-in bằng mã QR hợp lệ của đúng cổng sạc từ giờ bắt đầu đã đặt đến **trước thời điểm kết thúc đã đặt trừ 15 phút**. Quét mã hoặc xem trước thông tin chưa được coi là check-in thành công.
2. Tại hoặc sau hạn chót, đặt chỗ **CONFIRMED** chưa check-in được ghi nhận **CANCELLED** với lý do **NO_SHOW**, không phải trạng thái hết hạn thanh toán **EXPIRED**. Đến muộn không kéo dài phiên; kết thúc sớm không làm thay đổi giá gói đã mua.
3. Đặt chỗ no-show không còn giữ khung giờ, nhưng việc cổng sạc nhận đặt chỗ khác vẫn phụ thuộc điều kiện thiết bị và thời gian đặt trước. No-show hoàn **0%**, trừ trường hợp sự cố trạm được xác nhận đủ điều kiện hoàn tiền.

---

### 4. Nguyên tắc bảo toàn giá gói tại thời điểm đặt
1. Giá gói thời gian được hệ thống tính lại khi tạo đặt chỗ và lưu cùng chi tiết giá áp dụng tại thời điểm đó. Biểu giá theo kWh, công suất cổng sạc và điện năng ước tính là căn cứ tính giá gói, không phải hóa đơn theo điện năng thực đo. Không thu thêm phí dịch vụ hoặc hoa hồng booking.
2. Mọi sự thay đổi về biểu giá giờ cao điểm/thấp điểm (TOU Rates) hoặc giá điện của trạm sạc sau thời điểm đặt chỗ sẽ **chỉ áp dụng cho các booking mới** và tuyệt đối không làm thay đổi số tiền của các booking đã tạo trước đó.

---

### 5. Tiếp nhận & Xử lý sự cố kỹ thuật
1. Khi phát hiện sự cố, chủ trạm hoặc nhân viên được phân công ghi nhận và xử lý theo quyền vận hành: cổng sạc không phục vụ được dùng trạng thái **OFFLINE**; trụ sạc có trạng thái vận hành **OFFLINE** hoặc **MAINTENANCE** tùy tình huống. Bảo trì thông thường phải kiểm tra các đặt chỗ đã bán; sự cố khẩn cấp cần được ghi nhận riêng kèm lý do và các đặt chỗ bị ảnh hưởng.
2. Sự cố trạm được xác nhận đủ điều kiện hoàn **100% giá gói** trong MVP, kể cả giữa phiên; không hoàn trùng phần đã hoàn. Việc lập hoặc đóng phiếu hỗ trợ không tự thực hiện chuyển tiền. Owner đúng trạm nhận trách nhiệm thường lệ; Admin chỉ quyết định tài chính trong vụ việc cụ thể đã chuyển lên. Staff chỉ ghi nhận bằng chứng kỹ thuật. Refund core thực hiện bằng Simulator, Owner được thử lại khi hệ thống cho phép, không tự ghi kết quả chuyển tiền.

## Căn cứ nghiệp vụ
- ChargeOps Vault: Booking/README.
- ChargeOps Vault: Booking/01-backend-design.
- ChargeOps Vault: Connector/chargepoint-connector-invariants-t17.$document$,
'bkg067-2026-10-08-r1',
'vi'
);

-- English translation of operational-regulations; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'operational-regulations-en',
'OPERATIONAL_REGULATION',
'ALL',
'ChargeOps Platform Operating Regulations',
'ChargeOps · Operations',
'Rules for payment holds, check-in and no-shows, package-price snapshots, station incidents, and role-based support.',
$document$# ChargeOps Platform Operating Regulations

> Scope: This document summarizes ChargeOps operating rules based on the Vault, reviewed on 8 September 2026. Booking and payment behavior is described by the Booking v4.9 design; this does not confirm that every described feature is deployed. Applicable actions and transaction parameters come from the system response.

These rules apply to Drivers, station Owners, assigned Staff, and Admins within their respective permissions.

---

### 1. Preventing overlapping bookings
1. To prevent double bookings on the same charging connector, the system uses a pessimistic database lock while processing a booking-creation request.
2. Hold requests for the **same connector** are checked under the lock to prevent overlapping time ranges. This does not serialize every transaction across the platform.

---

### 2. Ten-minute payment hold
1. When a Driver's booking request is accepted, the system immediately holds the requested time range and sets the booking to **PENDING**.
2. The Driver has up to **10 minutes** to complete payment. The countdown starts when the booking is created.
3. If valid payment has not been confirmed by the deadline, the booking becomes **EXPIRED** and releases the time range. Late payments are reconciled separately. This payment-hold deadline is different from the cancellation grace period, which starts when payment is confirmed.

---

### 3. Check-in window and no-shows
1. The Driver must complete check-in with a valid QR code for the correct connector from the scheduled start time until **strictly before the scheduled end time minus 15 minutes**. Scanning the code or previewing details does not count as successful check-in.
2. At or after the cutoff, a **CONFIRMED** booking without check-in is recorded as **CANCELLED**, reason **NO_SHOW**; it is not a payment-hold expiry (**EXPIRED**). Late arrival does not extend the session, and ending early does not change the purchased package price.
3. A no-show booking releases its time range. Whether the connector can accept another booking still depends on equipment conditions and lead-time rules. A no-show receives a **0%** refund unless a station failure is confirmed as eligible for a refund.

---

### 4. Preserving the package price at booking time
1. The system recalculates the time-package price when a booking is created and stores the applicable price details with that booking. The station's per-kWh rate, connector power, and estimated energy are inputs to the package-price calculation; they are not a bill based on metered energy actually consumed. No additional service fee or booking commission is charged.
2. Changes to time-of-use (**TOU**) rates or the station's electricity price after a booking is created apply only to later bookings. They do not change the amount of a booking that was already created.

---

### 5. Technical incidents and responsibilities
1. When an incident is found, the Owner or assigned Staff record and handle it within their operating permissions. A connector that cannot serve uses **OFFLINE**; a charger may use **OFFLINE** or **MAINTENANCE**, depending on the situation. Routine maintenance must account for bookings already sold. An emergency incident is recorded separately with its reason and affected bookings.
2. A confirmed station failure may qualify for a **100% package-price refund** under the MVP, including a failure during a session; the same amount is not refunded twice. Creating or closing a support ticket does not itself transfer money. The Owner handles ordinary responsibility decisions; Admin makes a financial decision only in a specific escalated case; Staff records technical evidence. Refund core uses the Simulator, and the Owner may retry when the system permits. A simulated result is not evidence of a real bank transfer.

## Business references
- ChargeOps Vault: Booking/README.
- ChargeOps Vault: Booking/01-backend-design.
- ChargeOps Vault: Booking/06-bkg-002-system-config-and-booking-policy.
- ChargeOps Vault: Connector/chargepoint-connector-invariants-t17, connector states.
$document$,
'bkg067-2026-10-08-r1',
'en'
);

-- Source: docs/ChargeOps/Booking/README.md | Invariants; D-LIMIT
-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 2.1, 4, 5
-- Source: docs/ChargeOps/Booking/06-bkg-002-system-config-and-booking-policy.md | Section 2.1
INSERT INTO chargeops_legal_seed VALUES (
'booking-time-and-availability','OPERATIONAL_REGULATION','ALL',
'Quy định thời gian đặt chỗ và lịch khả dụng','ChargeOps · Đặt chỗ',
'Ngày bắt đầu hôm nay/ngày mai, đặt trước 60 phút, bước 30 phút, phiên qua ngày và phân biệt xem lịch với giữ chỗ.',
$document$# Quy định thời gian đặt chỗ và lịch khả dụng

> Phạm vi: Quy tắc theo thiết kế Booking v4.9, đối chiếu Vault ngày 08/09/2026. Tham số áp dụng cho giao dịch cụ thể do hệ thống trả về; tài liệu không xác nhận toàn bộ luồng đã được triển khai.

## 1. Chọn ngày, giờ và thời lượng
Theo mặc định v4.9, tài xế chọn ngày bắt đầu là hôm nay hoặc ngày mai theo thời gian nghiệp vụ của hệ thống. Đây không phải quyền chọn bất kỳ thời điểm nào trong 48 giờ tiếp theo. Phiên bắt đầu ngày mai vẫn có thể kết thúc vào ngày kế tiếp nếu giờ hoạt động cho phép.

Giờ bắt đầu phải cách thời điểm hệ thống xử lý ít nhất 60 phút và nằm trên lưới 30 phút. Ví dụ hiện tại 09:10 thì cận bắt đầu là 10:30; cận này chưa bảo đảm có cổng trống. Thời lượng có sàn 30 phút, tăng theo bước 30 phút. Giới hạn cụ thể phải lấy từ hệ thống; không coi mức tối đa 180 phút đang có trong code là một chính sách đã chốt vĩnh viễn.

## 2. Giờ hoạt động và phiên qua ngày
Toàn bộ khoảng sạc phải nằm trong các ca phục vụ hợp lệ. Chỉ kiểm tra đầu và cuối phiên không đủ nếu giữa phiên có khoảng trạm đóng cửa. Phiên qua đêm phải kiểm tra lịch tất cả các ngày liên quan.

Hai phiên được tiếp giáp ở giờ kết thúc/bắt đầu mà không bị xem là chồng lấn. Không tự cộng khoảng đệm 10 phút vào lịch; thời hạn giữ chỗ thanh toán 10 phút có ý nghĩa khác.

## 3. Xem lịch chưa phải giữ chỗ
Số cổng đang khả dụng và trạng thái đang mở trên trang tìm kiếm phản ánh lúc tra cứu, không bảo đảm còn lịch trống vào giờ tài xế muốn đặt. Xem giá không giữ cổng hoặc giữ giá; chỉ PENDING được tạo thành công mới giữ khung giờ trong hạn thanh toán.

Khi tạo đặt chỗ, máy chủ kiểm tra lại điều kiện, lịch và giá. Hai người không được giữ cùng cổng trong khoảng chồng lấn. Một tài xế đặt các cổng khác nhau trùng giờ có thể nhận cảnh báo; không suy ra lệnh cấm chung khi chưa có chính sách tương ứng.

## 4. Đến muộn và thay đổi cấu hình
Đến muộn không kéo dài phiên hoặc lùi giờ kết thúc. Thay đổi cấu hình hiện hành không được tự sửa các mốc đã lưu của giao dịch cũ. Đặt lại sau khi hết hạn giữ chỗ sử dụng dữ liệu tại lần đặt mới.

## Căn cứ nghiệp vụ
- ChargeOps Vault — Booking/README: Những điều không được thay đổi ngầm; D-LIMIT.
- Booking/01-backend-design: mục 2.1, 4 và 5, xem giá, xử lý thời gian và phiên qua ngày.
- Booking/06-bkg-002-system-config-and-booking-policy: mục 2.1, tham số mặc định.$document$,
'bkg067-2026-11-17-r1','vi');

-- English translation of booking-time-and-availability; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'booking-time-and-availability-en',
'OPERATIONAL_REGULATION',
'ALL',
'Booking Time and Availability Policy',
'ChargeOps · Booking v4.9',
'Today-or-tomorrow start dates, advance booking limits, operating hours, slot availability, and booking snapshots.',
$document$# Booking Time and Availability Policy

> Scope: These rules follow the ChargeOps Booking v4.9 design. The system supplies the applicable parameters for each transaction; this document does not confirm that every described flow is available in every runtime.

## 1. Start date, time, and duration

Under the v4.9 defaults, a Driver may choose a start date of today or tomorrow according to the system's business time in Vietnam (Asia/Ho_Chi_Minh). This is not permission to select any time within a rolling 48-hour window. A session that starts tomorrow may end on the following day if the station's operating schedule allows it.

The start time must be at least **60 minutes** after the system processes the request and must fall on the **30-minute grid**. For example, if it is 09:10, the earliest grid-aligned start is 10:30; that does not guarantee an available connector. The minimum duration is **30 minutes**, with additional duration in **30-minute** increments. Read the applicable limit from the system; do not treat the current 180-minute code limit as a permanently approved policy.

## 2. Operating hours and sessions crossing midnight

The entire charging interval must fit within valid service hours. Checking only the start and end is insufficient when the station closes during the interval. For a session crossing midnight, check the schedule for every calendar day it touches.

Two sessions may be adjacent at the previous session's end time without overlapping. Do not add a separate 10-minute turnaround buffer to the schedule; the 10-minute payment hold is a different rule.

## 3. Viewing availability does not reserve a slot

Connector availability and open status on search results describe the time of the search. They do not guarantee that a connector will remain free for the requested time. Viewing a price does not reserve a connector or lock the price. Only a successfully created **PENDING** booking holds the time slot during its payment window.

When a booking is created, the server checks eligibility, schedule, and price again. Two Drivers cannot hold overlapping times on the same connector. A Driver choosing different connectors at overlapping times may receive a warning; do not infer a general prohibition without an applicable policy.

## 4. Late arrival and configuration changes

Arriving late does not extend the session or move its scheduled end time. A configuration change does not automatically alter times or terms already saved to an existing booking. If a payment hold expires and the Driver books again, the new booking uses the data current at that time.

## Business references
- ChargeOps Vault: Booking/README, implicit-change invariants and D-LIMIT.
- ChargeOps Vault: Booking/01-backend-design, sections 2.1, 4, and 5.
- ChargeOps Vault: Booking/06-bkg-002-system-config-and-booking-policy, section 2.1.$document$,
'bkg067-2026-11-17-r1','en'
);

-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 2, 2.1, 2.3
-- Source: docs/ChargeOps/Booking/README.md | Invariants; D-PRICE
INSERT INTO chargeops_legal_seed VALUES (
'time-package-pricing-policy','OPERATIONAL_REGULATION','ALL',
'Chính sách giá gói thời gian và bảo toàn giá đặt chỗ','ChargeOps · Giá gói',
'Giá TOU, công suất và điện năng ước tính; giới hạn của hệ số 0,62; xác nhận lại khi giá thay đổi và giữ giá đã mua.',
$document$# Chính sách giá gói thời gian và bảo toàn giá đặt chỗ

> Phạm vi: Mô hình giá gói trong thiết kế Booking v4.9. Đây không phải chứng nhận điện năng thực đo hoặc xác nhận mọi API tính giá đã triển khai.

## 1. Sản phẩm tài xế mua
Tài xế mua gói sử dụng cổng sạc theo thời gian và trả đủ trước khi sử dụng. Đây không phải tiền cọc hoặc giao dịch quyết toán theo kWh thực đo. ChargeOps không thu phí dịch vụ hay hoa hồng booking; phí thuê bao license của chủ trạm là khoản riêng.

Chủ trạm thiết lập biểu giá theo kWh và khung giờ. Giá TOU được chọn theo khoảng giờ sạc, không theo lúc mở màn hình. Một gói đi qua nhiều khung giá được tách thành các dòng tương ứng.

## 2. Công thức của mô hình v4.9
Mỗi dòng lấy công suất cổng nhân số giờ sử dụng và hệ số 0,62 để tính điện năng ước tính, làm tròn HALF_UP đến một chữ số thập phân. Điện năng đã làm tròn được nhân với đơn giá theo kWh rồi làm tròn HALF_UP đến 1.000 đồng. Tổng gói bằng tổng tiền từng dòng, không làm tròn tổng thêm lần nữa.

Ví dụ một dòng 60 kW, 60 phút, đơn giá 3.400 đồng/kWh: điện năng ước tính 37,2 kWh; tiền trước làm tròn 126.480 đồng; giá dòng 126.000 đồng. Đây là ví dụ tính toán, không phải biểu giá chung của mọi trạm.

## 3. Giới hạn của số liệu ước tính
Hệ số 0,62 là giả định của prototype, chưa được hiệu chỉnh bằng dữ liệu sạc thực tế. Nó không phải hiệu suất được kiểm định, mức pin hoặc cam kết giao đủ lượng điện tính ra. Công suất danh định không chứng minh công suất xe thực nhận trong suốt phiên.

## 4. Xác nhận giá và lưu giao dịch
Giá trên màn chọn giờ là dự tính. Máy chủ tính lại khi tiếp tục đặt và khi tạo đặt chỗ. Nếu số tiền, nội dung giá hoặc chính sách khác thông tin đã đồng ý, tài xế phải xem và xác nhận lại; không tự tạo đặt chỗ theo giá mới.

Sau khi tạo PENDING thành công, giá gói cùng căn cứ tính được lưu cho giao dịch. Chủ trạm thay biểu giá không sửa giá booking đã tạo. Nếu giữ chỗ hết hạn, đặt lại dùng dữ liệu hiện hành. Kết thúc sớm không tự làm giảm giá gói đã mua.

## Căn cứ nghiệp vụ
- ChargeOps Vault — Booking/01-backend-design: mục 2, 2.1 và 2.3, công thức, xác nhận lại giá và nguồn gốc hệ số 0,62.
- Booking/README: nguyên tắc gói thời gian trả trước, không phí booking; quyết định D-PRICE.$document$,
'bkg067-2026-11-17-r1','vi');

-- English translation of time-package-pricing-policy; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'time-package-pricing-policy-en',
'OPERATIONAL_REGULATION',
'ALL',
'Time-Package Pricing Policy',
'ChargeOps · Booking v4.9',
'Time-package pricing, TOU rate selection, the unverified 0.62 estimate, price reconfirmation, and saved booking prices.',
$document$# Time-Package Pricing and Booking Price Protection

> Scope: This document describes the time-package pricing model in the ChargeOps Booking v4.9 design. It is not evidence of metered energy or confirmation that every pricing API has been deployed.

## 1. What the Driver buys

The Driver prepays for a time-based connector package. This is not a deposit and is not settled against energy measured in kWh. ChargeOps does not charge a service fee or booking commission; the station Owner's license subscription is separate.

The Owner sets rates per kWh and by time-of-use (TOU) period. The applicable TOU rate is selected according to the scheduled charging interval, not the time the price screen is opened. A package spanning multiple rate periods is split into corresponding price lines.

## 2. Booking v4.9 calculation

For each line, the connector's rated power is multiplied by the session duration in hours and by **0.62** to produce estimated energy. The estimate is rounded using HALF_UP to one decimal place. The rounded estimate is multiplied by the rate per kWh; the line amount is then rounded using HALF_UP to the nearest **VND 1,000**. The package total is the sum of its line amounts and is not rounded again.

Example: one line for a **60 kW** connector, **60 minutes**, and a rate of **VND 3,400/kWh** produces estimated energy of **37.2 kWh**. The amount before rounding is **VND 126,480**, so the line price is **VND 126,000**. This is a calculation example, not a universal rate for every station.

## 3. Limits of the estimate

The **0.62** factor is a prototype assumption and has not been calibrated against real charging data. It is not a validated efficiency, battery state, or promise that the calculated amount of energy will be delivered. Rated connector power does not prove the power received by a vehicle throughout a session.

## 4. Price confirmation and booking snapshot

The price shown while selecting a time is an estimate. The server calculates it again when the Driver continues and when the booking is created. If the amount, price breakdown, or policy differs from what the Driver accepted, the Driver must review and confirm again; the system must not create a booking using a newly changed price without that confirmation.

After a **PENDING** booking is created successfully, its package price and calculation basis are saved for that transaction. An Owner's later rate change does not change an existing booking's saved price. If the payment hold expires, a new booking uses the then-current data. Ending a session early does not automatically reduce the package price.

## Business references
- ChargeOps Vault: Booking/01-backend-design, sections 2, 2.1, and 2.3; calculation, price confirmation, and origin of the 0.62 factor.
- ChargeOps Vault: Booking/README, prepaid time packages, no booking fee, and decision D-PRICE.$document$,
'bkg067-2026-11-17-r1','en'
);

-- Source: docs/ChargeOps/Booking/README.md | Invariants
-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 2.2, 4, 6
-- Source: docs/ChargeOps/Booking/06-bkg-002-system-config-and-booking-policy.md | Section 1.3
-- Source: docs/ChargeOps/Booking/07-policy-ssot-and-dynamic-presentation.md | Section 2
INSERT INTO chargeops_legal_seed VALUES (
'cancellation-and-refund-policy',
'OPERATIONAL_REGULATION',
'ALL',
'Quy định hủy và hoàn tiền',
'ChargeOps · Hủy và hoàn tiền',
'Các trường hợp hủy, hạn được hoàn 100%, ví dụ tính giờ và khác biệt giữa đã hủy với đã hoàn tiền.',
$document$# Quy định hủy và hoàn tiền

Văn bản này nói rõ khi nào tài xế được hoàn tiền nếu hủy lượt đặt, cách tính hạn, và vì sao "đã hủy" khác "đã hoàn tiền". Các mốc trong ví dụ dùng cấu hình mặc định; mốc của từng lượt đặt được hiện trong chi tiết lượt đặt.

## Tóm tắt các trường hợp

- Hủy khi lượt đặt còn "Chờ xác nhận" (chưa trả tiền): không mất tiền.
- Hủy trước hạn hoàn đủ: hoàn **100%** giá gói.
- Hủy sau hạn hoàn đủ nhưng trước hạn check-in: hoàn **0%**.
- Không check-in kịp (vắng mặt): hoàn **0%**.
- Đã check-in hoặc đang sạc: không hủy được; kết thúc sớm không được hoàn.
- Lỗi trạm được xác nhận: hoàn **100%** theo quy trình sự cố, không theo nút hủy.

## 1. Hạn hoàn đủ

1. Hạn hoàn đủ là mốc **đến sớm hơn** trong hai mốc: 10 phút sau lúc thanh toán được xác nhận, và giờ bắt đầu đã đặt.
2. Yêu cầu hủy được máy chủ nhận **trước** hạn này thì được hoàn 100%. Đúng hạn hoặc sau hạn thì được hoàn 0%.
3. Ví dụ 1: thanh toán được xác nhận lúc 08:58, phiên bắt đầu 11:00. Hạn hoàn đủ là 09:08. Hủy lúc 09:07 được hoàn 100%; lúc 09:08 được hoàn 0%.
4. Ví dụ 2: thanh toán được xác nhận lúc 10:55, phiên bắt đầu 11:00. Hạn hoàn đủ là 11:00, vì giờ bắt đầu đến trước mốc 11:05.
5. Hạn này được chốt khi thanh toán được xác nhận. Cấu hình hệ thống thay đổi sau đó không kéo dài hay rút ngắn hạn của lượt đặt đã có.
6. Không có mức hoàn 50% và không hoàn theo số phút chưa dùng.

## 2. Xác nhận lại số tiền hoàn

1. Trước khi hủy, ứng dụng hiện số tiền sẽ được hoàn để bạn đồng ý.
2. Nếu trong lúc đó số tiền thay đổi (ví dụ bạn bấm đúng lúc vừa qua hạn), lượt đặt **chưa bị hủy**. Ứng dụng hiện số tiền mới và hỏi lại bạn.
3. Hệ thống không bao giờ tự hủy với mức 0% khi bạn vừa đồng ý mức 100%.

## 3. Đã hủy khác đã hoàn tiền

1. Hủy thành công nghĩa là lượt đặt đã đóng và cổng được nhả.
2. Khoản hoàn có trạng thái riêng trong chi tiết lượt đặt. Khoản hoàn có thể vẫn đang xử lý sau khi lượt đặt đã hủy.
3. Bản demo dùng môi trường thử nghiệm, nên "hoàn thành công" không có nghĩa là tiền thật đã về tài khoản của bạn.

## 4. Câu hỏi thường gặp

**Tôi bấm hủy trước hạn nhưng mạng chậm, máy chủ nhận sau hạn thì sao?** Mốc được tính theo lúc máy chủ nhận, nên mức hoàn có thể đổi. Khi đó ứng dụng sẽ hỏi lại bạn trước khi hủy.

**Phiếu hỗ trợ đã đóng, tôi đã được hoàn chưa?** Chưa chắc. Hãy xem trạng thái khoản hoàn trong chi tiết lượt đặt.

**Trạm hỏng, tôi có nên bấm hủy không?** Không. Hãy gửi phiếu hỗ trợ loại "Sự cố sạc pin". Hủy do đổi ý chỉ được hoàn theo hạn ở mục 1.$document$,
'legal-2026-11-28-r2','vi');
-- Source: docs/ChargeOps/Booking/README.md | Check-in invariant
-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 4, 5, 7
-- Source: docs/ChargeOps/Booking/02-api-contract.md | QR flow; capabilities and errors
-- Source: docs/ChargeOps/Knowledge/Published/check-in-and-no-show.vi.md
INSERT INTO chargeops_legal_seed VALUES (
'qr-check-in-and-no-show-policy',
'OPERATIONAL_REGULATION',
'ALL',
'Check-in, vắng mặt và kết thúc phiên',
'ChargeOps · Check-in',
'Khi nào được check-in, cách quét mã QR, khi nào bị tính vắng mặt và phiên sạc kết thúc ra sao.',
$document$# Check-in, vắng mặt và kết thúc phiên

Văn bản này nói rõ khi nào tài xế được check-in, cách quét mã QR, khi nào bị tính vắng mặt, và phiên sạc kết thúc thế nào. Giờ dùng trong ví dụ là giờ Việt Nam.

## Tóm tắt nhanh

- Check-in được từ **giờ bắt đầu** đến **trước giờ kết thúc trừ 15 phút**.
- Quét mã QR rồi bấm xác nhận. Chỉ quét thôi chưa phải là check-in.
- Không check-in kịp: lượt đặt bị hủy do vắng mặt, hoàn 0%.
- Đến muộn không kéo dài phiên. Phiên tự kết thúc đúng giờ kết thúc.

## 1. Khi nào được check-in

1. Chỉ lượt đặt "Đã xác nhận" (đã thanh toán thành công) mới check-in được.
2. Cửa sổ check-in mở từ giờ bắt đầu và đóng **trước** mốc giờ kết thúc trừ 15 phút.
3. Ví dụ phiên 14:00–15:00: check-in được từ 14:00 đến trước 14:45; đúng 14:45 là đã đóng.
4. Ví dụ phiên 30 phút 14:00–14:30: bạn chỉ có 15 phút đầu, từ 14:00 đến trước 14:15.
5. Đồng hồ của máy chủ quyết định, không phải đồng hồ điện thoại.

## 2. Quét mã và xác nhận

1. Quét mã QR dán trên **đúng cổng đã đặt**. Ứng dụng hiện màn hình xem trước với trạm, cổng và giờ của bạn.
2. Kiểm tra thông tin rồi bấm xác nhận. Máy chủ kiểm tra lượt đặt, cổng, cửa sổ thời gian và mã trước khi ghi nhận check-in.
3. Mã check-in có thời hạn. Nếu mã đã hết hạn hoặc đã được dùng, hãy quét lại mã của đúng cổng.
4. Không chia sẻ mã và không dùng mã của cổng khác để lách kiểm tra.

## 3. Vắng mặt và đến muộn

1. Tới hạn check-in mà lượt đặt "Đã xác nhận" chưa được check-in, lượt đặt chuyển sang "Đã hủy" với lý do vắng mặt. Thông thường bạn được hoàn 0%.
2. Vắng mặt không làm mất quyền báo sự cố. Nếu sau đó xác nhận được là lỗi trạm, bạn vẫn được hoàn 100% giá gói.
3. Đến muộn không lùi giờ kết thúc, không kéo dài thời lượng đã mua và không được hoàn phần thời gian đã mất.

## 4. Trong và sau phiên sạc

1. Sau khi check-in, lượt đặt không còn hủy được để lấy lại tiền.
2. Phiên tự kết thúc đúng giờ kết thúc. Kết thúc sớm không được hoàn phần thời gian còn lại.
3. Nếu có sự cố trong phiên, hãy báo qua phiếu hỗ trợ. Trạm dừng phiên an toàn trước, rồi mới quyết định về tiền. Dừng phiên hay đóng phiếu không có nghĩa là đã hoàn tiền.
4. Trạng thái thiết bị và phiên sạc trong bản demo là mô phỏng.

## 5. Hạn được chốt theo từng lượt đặt

1. Hạn check-in, giá và các mốc khác được chốt khi lượt đặt được tạo.
2. Cấu hình hệ thống thay đổi sau đó không gia hạn hay rút ngắn lượt đặt cũ.$document$,
'legal-2026-11-28-r2','vi');

-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 2, 4, 6
-- Source: docs/ChargeOps/Booking/02-api-contract.md | Payment flow and scenarios
INSERT INTO chargeops_legal_seed VALUES (
'payment-reconciliation-policy',
'OPERATIONAL_REGULATION',
'ALL',
'Quy định đặt chỗ và thanh toán',
'ChargeOps · Thanh toán',
'Giá gói, hạn giữ chỗ 10 phút, khi nào lượt đặt được xác nhận và cách xử lý tiền thiếu, dư hoặc đến trễ.',
$document$# Quy định đặt chỗ và thanh toán

> **Bản demo đồ án tốt nghiệp.** Thanh toán chạy trên môi trường thử nghiệm (SePay Test Mode hoặc trình mô phỏng). Hệ thống chặn kết nối tới môi trường thanh toán thật, nên không có tiền thật bị chuyển.

Văn bản này giải thích giá gói, hạn giữ chỗ 10 phút, khi nào lượt đặt được xác nhận, và cách xử lý tiền thiếu, dư hoặc đến trễ. Ví dụ dùng cấu hình mặc định và giờ Việt Nam.

## Tóm tắt nhanh

- Trả trước toàn bộ giá gói thời gian. Không đặt cọc, không nạp ví, không có phí hay hoa hồng.
- Lượt đặt được giữ **10 phút kể từ lúc bấm đặt**. Thanh toán lại không cộng thêm thời gian.
- Lượt đặt chỉ chắc chắn được giữ khi ứng dụng hiện "Đã xác nhận".
- Tiền thiếu, dư, đến trễ hoặc không khớp được đối soát riêng.

## 1. Giá gói

1. Bạn mua quyền dùng một cổng sạc trong một khoảng thời gian. Giá gói không phải hóa đơn theo số kWh thực đo.
2. Xem giá chưa giữ chỗ và chưa giữ giá. Khi bạn bấm đặt, hệ thống tính lại giá. Nếu giá hoặc chính sách khác lúc bạn xem, bạn phải đồng ý lại.
3. Khi lượt đặt được tạo, giá được chốt cho lượt đặt đó.
4. Phí license của chủ trạm là khoản riêng giữa chủ trạm và ChargeOps, không cộng vào giá của bạn.

## 2. Hạn giữ chỗ 10 phút

1. Lượt đặt mới ở trạng thái "Chờ xác nhận" và được giữ 10 phút kể từ lúc tạo.
2. Tạo lại mã thanh toán hay thử thanh toán lại không kéo dài hạn này.
3. Ví dụ: tạo lúc 08:50 thì hạn là 09:00. Thanh toán được xác nhận lúc 08:59 vẫn kịp; lúc 09:00 là đã hết hạn.
4. Hết hạn mà chưa được xác nhận, lượt đặt chuyển sang "Hết hạn giữ chỗ" và cổng được nhả cho người khác.

## 3. Khi nào lượt đặt được xác nhận

1. Lượt đặt chuyển sang "Đã xác nhận" khi hệ thống nhận được khoản thanh toán hợp lệ: đúng số tiền, đúng mã tham chiếu và trong hạn giữ chỗ.
2. Trang báo thành công của cổng thanh toán, hay việc quay lại ứng dụng, chưa chứng minh lượt đặt đã được xác nhận. Hãy xem trạng thái trong ứng dụng.
3. Thời điểm xác nhận đầu tiên được ghi lại, và hạn hoàn đủ khi hủy được tính từ đó. Thông báo lặp lại không đặt lại các mốc này.

## 4. Tiền thiếu, dư, đến trễ hoặc không khớp

1. Nhiều khoản thiếu không được cộng dồn để xác nhận lượt đặt.
2. Khoản dư không được cắt bớt để xác nhận lượt đặt.
3. Khoản không khớp hoặc đến sau hạn được lưu lại để đối soát riêng, và không làm lượt đặt đã hết hạn hay đã hủy hoạt động trở lại.
4. Một thông báo lặp lại của cùng giao dịch không bị tính là thu hai lần. Hai khoản chuyển với mã tham chiếu khác nhau là hai khoản riêng.
5. Ví dụ: lượt đặt 120.000 đ đã được thanh toán đúng, rồi có thêm một khoản 120.000 đ nữa. Khoản thứ hai không được tính cho lượt đặt; nó được đối soát riêng và không có cam kết tự động trả lại.

## 5. Hai mốc 10 phút khác nhau

1. **Hạn giữ chỗ** tính từ lúc **bấm đặt**: quá hạn thì lượt đặt hết hạn.
2. **Hạn hoàn đủ khi hủy** tính từ lúc **thanh toán được xác nhận**, và không muộn hơn giờ bắt đầu.
3. Ví dụ: tạo lúc 08:50, xác nhận lúc 08:58, phiên bắt đầu 11:00. Hạn giữ chỗ là 09:00. Hạn hoàn đủ là 09:08. Hai mốc này không cộng dồn với nhau.$document$,
'legal-2026-11-28-r2','vi');

-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 2, 6, 7
-- Source: docs/ChargeOps/Booking/README.md | Station failure invariant; MVP scope
-- Source: docs/ChargeOps/Knowledge/Published/station-failure-and-responsibility.vi.md
INSERT INTO chargeops_legal_seed VALUES (
'station-incident-and-support-policy',
'OPERATIONAL_REGULATION',
'ALL',
'Sự cố trạm và trách nhiệm xử lý',
'ChargeOps · Hỗ trợ',
'Ai làm gì khi trạm gặp sự cố, khi nào được chuyển lên Quản trị viên và khi nào tài xế được hoàn 100%.',
$document$# Sự cố trạm và trách nhiệm xử lý

Văn bản này áp dụng cho tài xế, nhân viên trạm, chủ trạm và Quản trị viên ChargeOps. Nó cho biết ai làm gì khi trạm gặp sự cố, và khi nào tài xế được hoàn tiền.

## Tóm tắt: ai làm gì

- **Tài xế**: gửi phiếu hỗ trợ cho lượt đặt bị ảnh hưởng.
- **Nhân viên trạm**: kiểm tra và ghi nhận tình trạng kỹ thuật.
- **Chủ trạm**: quyết định có phải lỗi trạm hay không.
- **Quản trị viên ChargeOps**: chỉ xem xét phiếu đã được chuyển lên, và có thể xác định tài xế được hoàn tiền kể cả khi chủ trạm không đồng ý.
- **Kết quả**: lỗi trạm được xác nhận thì tài xế được hoàn 100% giá gói.

## 1. Báo sự cố

1. Tài xế gửi phiếu hỗ trợ loại "Sự cố sạc pin", gắn với lượt đặt và mô tả điều đã xảy ra.
2. Nếu thiết bị có dấu hiệu nguy hiểm (nóng, khói, tia lửa), hãy ngừng sạc, tránh xa và báo người tại trạm trước. Chuyện hoàn tiền xử lý sau qua phiếu hỗ trợ.
3. Với lượt đặt chưa check-in, tài xế không nên dùng hủy do đổi ý để thay cho việc báo sự cố, vì hủy do đổi ý chỉ được hoàn theo hạn hủy.

## 2. Nhân viên trạm

1. Nhân viên được phân công tại trạm kiểm tra thiết bị và ghi kết luận kỹ thuật vào phiếu.
2. Kết luận kỹ thuật là thông tin tham khảo. Nhân viên không quyết định trách nhiệm, không cấp hoàn tiền và không bấm thử lại hoàn tiền.

## 3. Chủ trạm

1. Chủ trạm xem phiếu ở trang "Hỗ trợ" và quyết định có nhận lỗi trạm hay không.
2. Chủ trạm nên trả lời trong 24 giờ kể từ tin nhắn gần nhất của tài xế.
3. Chủ trạm vẫn có thể nhận lỗi trạm sau khi phiếu đã được chuyển lên Quản trị viên. Trong lúc phiếu đang được Quản trị viên xem xét, trạm có thể bị tạm khóa việc ghi thêm kết luận kỹ thuật.

## 4. Chuyển lên Quản trị viên

Tài xế có thể yêu cầu Quản trị viên ChargeOps xem xét khi:

- trạm chưa trả lời sau 24 giờ kể từ tin nhắn gần nhất của tài xế; hoặc
- trạm kết luận không phải lỗi thiết bị và tài xế không đồng ý.

Quản trị viên có thể trả phiếu về trạm để tiếp tục xử lý, kết thúc phiếu kèm lý do, hoặc xác định tài xế được hoàn tiền. Nếu Quản trị viên kết luận chưa đủ căn cứ, không có khoản hoàn mới nào được tạo, còn khoản hoàn đã có từ trước vẫn giữ nguyên. Quản trị viên chỉ quyết định về tiền trong phiếu cụ thể đã được chuyển lên; không có hàng chờ duyệt hoàn tiền chung cho toàn hệ thống.

## 5. Hoàn tiền khi lỗi trạm được xác nhận

1. Tài xế được hoàn 100% giá gói, kể cả khi sự cố xảy ra giữa phiên hoặc sau khi lượt đặt bị tính vắng mặt.
2. Không hoàn theo phần thời gian còn lại. Mỗi lượt đặt được hoàn tối đa một lần giá gói.
3. Lượt đặt phải có khoản thanh toán hợp lệ. Tiền dư, đến trễ hoặc không khớp được đối soát riêng.
4. Xác nhận lỗi trạm và chuyển tiền là hai bước khác nhau. Trạng thái khoản hoàn được theo dõi riêng (xem "Hoàn tiền và sổ đối soát của chủ trạm").
5. Phiếu đã đóng không có nghĩa là tiền đã được hoàn.$document$,
'legal-2026-11-28-r2','vi');
-- Source: docs/ChargeOps/License/license-station-eligibility-policy.vi.md | Final policy sections 4-7
-- Source: docs/ChargeOps/Discovery/driver-station-discovery-flow.vi.md | FR02/FR03/FR04
-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 5, 7
INSERT INTO chargeops_legal_seed VALUES (
'station-discovery-and-eligibility-policy','OPERATIONAL_REGULATION','ALL',
'Điều kiện hiển thị trạm và tiếp nhận đặt chỗ','ChargeOps · Điều kiện trạm',
'Tách trạng thái trạm, license, trụ và cổng; điều kiện tìm kiếm/booking; bảo toàn giao dịch đã được nhận hợp lệ.',
$document$# Điều kiện hiển thị trạm và tiếp nhận đặt chỗ

> Phạm vi: Chính sách Station–License và thiết kế discovery/booking trong Vault. Phần đặt trước theo v4.9 không phải xác nhận toàn bộ hành vi đã triển khai.

## 1. Các điều kiện độc lập
Trạng thái trạm thể hiện phê duyệt và vận hành trên nền tảng. License thể hiện quyền nhận nghiệp vụ mới theo thuê bao. Trạng thái cấp thiết bị của trụ và trạng thái sử dụng của cổng phản ánh những vấn đề khác. Không tự đồng bộ tất cả thành một trạng thái chung.

Ví dụ trạm ACTIVE, license SUSPENDED, trụ đã kích hoạt, cổng AVAILABLE vẫn là tổ hợp dữ liệu có thể tồn tại. Cổng sẵn sàng về phần cứng không làm license trở lại hiệu lực.

## 2. Xuất hiện trong tìm kiếm
Trạm phải ACTIVE, có license ACTIVE trong khoảng từ ngày bắt đầu đến trước thời điểm hết hạn, có trụ đã kích hoạt và cổng AVAILABLE. License còn ghi ACTIVE nhưng đã qua expiresAt không đủ điều kiện, kể cả tác vụ cập nhật trạng thái chạy chậm.

Đang mở, khoảng cách, số cổng sẵn sàng và giá từ trên thẻ trạm là thông tin tra cứu. Giá từ theo kWh không phải tổng giá gói cụ thể; số cổng sẵn sàng không bảo đảm lịch trống trong giờ khách chọn.

## 3. Kiểm tra khi đặt chỗ
Tạo booking còn kiểm tra cổng cụ thể, toàn bộ giờ hoạt động, biểu giá và khoảng trống. Thấy trạm trên màn hình không thay thế kiểm tra máy chủ. Yêu cầu có thể bị từ chối nếu điều kiện thay đổi sau tra cứu.

Thiết kế v4.9 phân biệt cổng IN_USE hiện tại với lịch tương lai: không suy ra cổng bận lúc này thì mọi giờ sau đều không được đặt. Cổng không phục vụ được hoặc trụ bảo trì vẫn cần chặn theo quy tắc thiết bị.

## 4. License mất hiệu lực
Trạm không nhận booking mới và không xuất hiện trong discovery khi license không còn dùng được. Owner/Admin vẫn quản lý dữ liệu theo quyền. Không tự hủy booking đã xác nhận hoặc cắt phiên đang chạy chỉ vì license thay đổi.

PENDING được nhận hợp lệ có thể hoàn tất thanh toán trong hạn nếu trạm còn phục vụ được. Bảo toàn giao dịch do license thay đổi không có nghĩa bỏ qua sự cố thực tế, đình chỉ vì an toàn hoặc quyết định vận hành riêng.

## Căn cứ nghiệp vụ
- ChargeOps Vault — License/license-station-eligibility-policy.vi: phần policy cuối, mục 4–7.
- Discovery/driver-station-discovery-flow.vi: tìm kiếm, chi tiết và lịch khả dụng FR02/FR03/FR04.
- Booking/01-backend-design: mục 5 và 7, lịch tương lai và giao dịch đã được nhận.$document$,
'bkg067-2026-11-17-r1','vi');

-- English translation of station-discovery-and-eligibility-policy; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'station-discovery-and-eligibility-policy-en','OPERATIONAL_REGULATION','ALL',
'Station Discovery and Booking Eligibility Policy','ChargeOps · Station eligibility',
'Distinguishes station approval, license validity, equipment readiness, discovery visibility, and booking acceptance.',
$document$# Station Discovery and Booking Eligibility Policy

> Scope: This policy summarizes the Station–License rules and the discovery/booking design in the ChargeOps Vault. The Booking v4.9 design does not confirm that every described behavior is deployed.

## 1. Independent conditions

Station status represents platform approval and station operations. A license represents the right to accept new business through the platform. Charger activation and connector runtime status represent separate equipment conditions. These states must not be treated as one synchronized status.

For example, a station can be **ACTIVE** while its license is **SUSPENDED**, its charger is activated, and its connector is **AVAILABLE**. Equipment readiness does not make the license valid again.

## 2. Appearing in Driver search

A station must be **ACTIVE**, have an **ACTIVE** license within its effective period—from startAt up to but not including expiresAt—and have an activated charger with an **AVAILABLE** connector. A license whose status still says **ACTIVE** is not eligible after expiresAt, even if a status-update job is delayed.

Open status, distance, connector availability, and a displayed station rate are search information. A per-kWh rate is not the total price of a time package, and an available connector count does not guarantee an open slot during the Driver's requested time.

## 3. Checks when creating a booking

Booking creation also checks the selected connector, the complete operating-hours interval, rates, and open time slots. Seeing a station in search does not replace server-side checks; a request may be rejected if conditions changed after the search.

The Booking v4.9 design distinguishes a connector that is **IN_USE** now from future schedule availability. Do not infer that a connector being busy now makes every later time unavailable. A connector that cannot serve a booking or a charger under maintenance must still be blocked under the applicable equipment rules.

## 4. When a license is no longer usable

A station with an unusable license cannot accept new bookings and does not appear in Driver discovery. Owners and Admins may still manage data within their authorized scope. A license change does not automatically cancel confirmed bookings or stop a session already in progress.

A valid **PENDING** booking may complete payment during its hold period if the station can still serve it. Preserving a booking because of a license change does not mean ignoring an actual service incident, a safety suspension, or a separate operational decision.

## Business references
- ChargeOps Vault: License/license-station-eligibility-policy.vi, policy sections 4–7.
- ChargeOps Vault: Discovery/driver-station-discovery-flow.vi, search, details, and availability (FR02/FR03/FR04).
- ChargeOps Vault: Booking/01-backend-design, sections 5 and 7.$document$,
'bkg067-2026-11-17-r1','en'
);

-- Source: docs/ChargeOps/License/license-admin-backend-api-design.md | Glossary; sections 7.4-7.7
-- Source: docs/ChargeOps/License/license-station-eligibility-policy.vi.md | Existing bookings
INSERT INTO chargeops_legal_seed VALUES (
'license-lifecycle-and-renewal-policy','LICENSE_AGREEMENT','OWNER',
'Quy định hiệu lực, gia hạn và đình chỉ thuê bao trạm','ChargeOps · Vòng đời license',
'Kỳ tháng/năm lịch, gia hạn tạo kỳ mới, đình chỉ không dừng đồng hồ và phân biệt hủy kỳ với chấm dứt quan hệ cấp phép.',
$document$# Quy định hiệu lực, gia hạn và đình chỉ thuê bao trạm

> Phạm vi: Chính sách lifecycle trong Vault. Phần kiểm soát cấp phép xuyên kỳ được nguồn mô tả là template thiết kế; không coi template là chức năng đã triển khai đầy đủ.

## 1. Ý nghĩa và thời hạn
License là quyền sử dụng phần mềm theo từng trạm, không phải giấy phép kinh doanh của cơ quan nhà nước. Thanh toán B2B ngoài nền tảng tách khỏi giao dịch tài xế.

Kỳ tháng được tính bằng một tháng lịch, kỳ năm bằng một năm lịch theo múi giờ Asia/Ho_Chi_Minh, không quy đổi cứng thành 30 hoặc 365 ngày. Khoảng hiệu lực bao gồm startAt, không bao gồm expiresAt. Đúng thời điểm hết hạn thì kỳ không còn quyền nhận nghiệp vụ mới.

## 2. Trạng thái và kích hoạt lại
PENDING là kỳ đã tạo nhưng chưa có hiệu lực. ACTIVE chỉ dùng được trong khoảng hiệu lực. SUSPENDED là đình chỉ tạm thời và đồng hồ thời hạn vẫn chạy. CANCELLED và EXPIRED là trạng thái kết thúc của kỳ, không được bật lại thành ACTIVE.

Kích hoạt lại áp dụng cho kỳ SUSPENDED còn thời hạn và đáp ứng điều kiện gỡ đình chỉ, khác với gia hạn.

## 3. Gia hạn tạo kỳ mới
Gia hạn không kéo dài hoặc ghi đè kỳ cũ. Kỳ mới có mã riêng, liên kết kỳ nguồn và lưu gói, phí, chủ trạm tại thời điểm tạo.

Kỳ ACTIVE còn hiệu lực được gia hạn sớm thành kỳ PENDING bắt đầu khi kỳ hiện tại kết thúc. Với kỳ EXPIRED, kỳ mới bắt đầu tại thời điểm gia hạn hợp lệ. Không gia hạn từ PENDING, SUSPENDED hoặc CANCELLED để vượt điều kiện quản trị.

Kỳ nguồn phải là kỳ mới nhất và chưa có kỳ kế tiếp. Mỗi nguồn chỉ có một kỳ kế tiếp trực tiếp, kể cả kỳ kế tiếp đó đã bị hủy. Phạm vi hiện tại chỉ đặt trước một kỳ, không gia hạn tiếp từ PENDING.

## 4. Hủy một kỳ và kiểm soát xuyên kỳ
Hủy một kỳ chỉ chấm dứt kỳ được chọn, không tự hủy kỳ kế tiếp. Chấm dứt quan hệ cấp phép của trạm là quyết định rộng hơn, không được diễn đạt chung thành hủy license.

Vault mô tả COMPLIANCE_HOLD và REVOKED ở cấp trạm để chặn cấp mới, gia hạn hoặc kích hoạt xuyên kỳ. Đây là template cần triển khai đầy đủ; không suy ra trạng thái một kỳ tự thực hiện tất cả kiểm soát đó. Không dùng kỳ mới để vượt qua quyết định đình chỉ còn hiệu lực.

## 5. Giao dịch tài xế
License thay đổi không tự sửa trạng thái trạm, trụ hoặc cổng, không tự hủy booking đã xác nhận hay phiên đang chạy. Sự cố hoặc quyết định an toàn khiến trạm không phục vụ được có quy trình xử lý riêng.

## Căn cứ nghiệp vụ
- ChargeOps Vault — License/license-admin-backend-api-design: Glossary, mục 7.4–7.7, kỳ mới, lineage, kiểm soát cấp phép và recovery.
- License/license-station-eligibility-policy.vi: bảo toàn giao dịch đã được nhận.$document$,
'bkg067-2026-11-17-r1','vi');

-- English translation of license-lifecycle-and-renewal-policy; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'license-lifecycle-and-renewal-policy-en','LICENSE_AGREEMENT','OWNER',
'Station License Validity, Renewal, and Suspension Policy','ChargeOps · License lifecycle',
'License effective periods, terminal and suspended states, renewal as a new term, and limits of cross-term controls.',
$document$# Station License Validity, Renewal, and Suspension Policy

> Scope: This document summarizes the license lifecycle rules in the ChargeOps Vault. Cross-period license controls are described as a design template; this document does not confirm that the template has been fully implemented.

## 1. Meaning and term

A license is a per-station software subscription, not a government business permit. B2B license payment is separate from Driver transactions.

A monthly term follows one calendar month and an annual term follows one calendar year in the **Asia/Ho_Chi_Minh** time zone; neither is converted to a fixed 30 or 365 days. The effective interval includes startAt and excludes expiresAt. At the exact expiration time, the term no longer grants eligibility for new business.

## 2. States and reactivation

**PENDING** means a term has been created but is not yet effective. **ACTIVE** is usable only within its effective interval. **SUSPENDED** is a temporary suspension; the term's clock continues to run. **CANCELLED** and **EXPIRED** are terminal states and must not be changed back to **ACTIVE**.

Reactivation applies to a **SUSPENDED** term that is still within its validity period and meets the conditions for lifting the suspension. Reactivation is different from renewal.

## 3. Renewal creates a new term

Renewal does not extend or overwrite the old term. It creates a new term with its own identifier, a link to the source term, and a snapshot of the plan, fee, and Owner at creation time.

An **ACTIVE** term that is still valid may be renewed early into a **PENDING** term that starts when the current term ends. For an **EXPIRED** source term, a valid renewal starts a new term at the time of renewal. Renewal is not allowed from **PENDING**, **SUSPENDED**, or **CANCELLED** terms as a way to bypass management conditions.

The source must be the latest term and must not already have a successor. Each source term may have only one direct successor, even if that successor was cancelled. The current scope allows only one future term; it does not allow renewal from a **PENDING** term.

## 4. Cancelling a term and cross-term controls

Cancelling a term ends only the selected term; it does not automatically cancel its successor. Ending the station's license relationship is a broader decision and must not be described as simply cancelling one term.

The Vault describes station-level **COMPLIANCE_HOLD** and **REVOKED** states to block new grants, renewals, or reactivation across the term chain. These controls are a template that requires full implementation. Do not infer that a state on one term performs all of these station-level controls, or use a new term to bypass a suspension that remains in effect.

## 5. Driver transactions

A license change does not automatically change station, charger, or connector status, cancel a confirmed booking, or stop a session in progress. A real service incident or safety decision follows its separate operational process.

## Business references
- ChargeOps Vault: License/license-admin-backend-api-design, glossary and sections 7.4–7.7.
- ChargeOps Vault: License/license-station-eligibility-policy.vi, preservation of accepted transactions.$document$,
'bkg067-2026-11-17-r1','en'
);

-- Role source: docs/ChargeOps/glossary-and-business-rules-ssot.md | BR-ACC-01 supersession
-- Role implementation: docs/ChargeOps/Station/staff-operations-backend-rebaseline-2026-10-05.vi.md
-- Source: docs/ChargeOps/Booking/01-backend-design.md | Section 7
INSERT INTO chargeops_legal_seed VALUES (
'station-staff-access-policy',
'OPERATIONAL_REGULATION',
'OWNER',
'Quy định nhân viên trạm: quyền và giới hạn',
'ChargeOps · Nhân viên trạm',
'Nhân viên trạm được làm gì, không được làm gì và quyền thay đổi ra sao khi phân công kết thúc.',
$document$# Quy định nhân viên trạm: quyền và giới hạn

Văn bản này dành cho chủ trạm và nhân viên trạm. Nó cho biết nhân viên được làm gì, không được làm gì, và quyền thay đổi ra sao khi phân công kết thúc.

## Tóm tắt nhanh

- Nhân viên chỉ làm việc ở **trạm được giao**, khi phân công còn hiệu lực.
- Nhân viên lo vận hành và ghi nhận tình trạng kỹ thuật. Nhân viên **không** đụng đến tiền, giấy phép hay quyết định hoàn tiền.
- Phân công kết thúc thì quyền tại trạm đó kết thúc ngay.

## 1. Trở thành nhân viên trạm

1. Chủ trạm gửi lời mời ở trang "Nhân viên" và chọn trạm giao việc.
2. Người được mời chấp nhận lời mời để có vai trò nhân viên trạm. Một tài khoản tài xế đang có cũng có thể nhận lời mời này.
3. Vai trò nhân viên tự nó không cho quyền ở mọi trạm. Quyền chỉ có ở trạm nằm trong phân công còn hiệu lực.

## 2. Nhân viên được làm gì tại trạm được giao

- Xem tổng quan trạm, trụ sạc, cổng sạc và các lượt đặt tại trạm.
- Cập nhật trạng thái vận hành của trụ và cổng sạc, ví dụ khi thiết bị hỏng hoặc đang bảo trì.
- Tiếp nhận và trả lời phiếu hỗ trợ của tài xế.
- Ghi kết luận kỹ thuật cho sự cố, ví dụ "Lỗi phía trạm" hoặc "Không phải lỗi phía trạm". Kết luận này là thông tin để chủ trạm quyết định, không phải quyết định hoàn tiền.

## 3. Nhân viên không được làm gì

- Xem số tiền, doanh thu, thông tin thanh toán hoặc tài khoản ngân hàng.
- Quản lý giấy phép hay biểu giá.
- Quyết định có phải lỗi trạm hay không, cấp hoàn tiền hoặc bấm thử lại hoàn tiền.
- Xem hoặc sửa dữ liệu của trạm khác.

## 4. Khi phân công kết thúc

1. Quyền tại trạm đó chấm dứt đối với mọi thao tác mới.
2. Máy chủ kiểm tra quyền ở từng yêu cầu. Việc giao diện vẫn hiện một nút không có nghĩa là thao tác đó được phép.

## 5. Trách nhiệm chung

1. Chủ trạm không đưa tài khoản của mình cho nhân viên dùng để vượt giới hạn.
2. Khi ghi nhận sự cố, hãy gắn đúng trạm và lượt đặt, và mô tả rõ những gì bạn quan sát được.
3. Phiếu đã được nhân viên xử lý không có nghĩa là tài xế đã được hoàn tiền.
4. Nếu thấy mình xem được dữ liệu ngoài phạm vi được giao, hãy báo cho chủ trạm hoặc Quản trị viên ChargeOps để kiểm tra lại phân công.$document$,
'legal-2026-11-28-r2','vi');
-- English translation of station-staff-access-policy; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'station-staff-access-policy-en',
'OPERATIONAL_REGULATION',
'OWNER',
'Station Staff: Permissions and Limits',
'ChargeOps · Station staff',
'What station staff can and cannot do, and how access changes when an assignment ends.',
$document$# Station Staff: Permissions and Limits

This document is for station owners and station staff. It explains what staff can and cannot do, and how their access changes when an assignment ends.

## Quick summary

- Staff only work at **the stations they are assigned to**, while the assignment is active.
- Staff handle operations and record technical findings. Staff **never** handle money, licenses or refund decisions.
- When an assignment ends, access to that station ends immediately.

## 1. Becoming station staff

1. The station owner sends an invitation from the "Staff" page and picks the stations to assign.
2. The invited person accepts the invitation to get the station staff role. An existing driver account can also accept an invitation.
3. The staff role by itself grants no access to any station. Access exists only at stations in an active assignment.

## 2. What staff can do at assigned stations

- View the station overview, chargers, connectors and bookings at the station.
- Update the operating status of chargers and connectors, for example when equipment breaks or is under maintenance.
- Receive and reply to drivers' support tickets.
- Record technical findings for incidents, such as "Station failure" or "Not a station failure". A finding is information for the owner's decision, not a refund decision.

## 3. What staff cannot do

- See amounts, revenue, payment details or bank accounts.
- Manage licenses or rates.
- Decide whether there was a station failure, grant refunds or retry refunds.
- View or edit another station's data.

## 4. When an assignment ends

1. Access to that station ends for every new action.
2. The server checks permissions on every request. A button still visible on screen does not mean the action is allowed.

## 5. Shared responsibilities

1. Owners must not hand their own account to staff to get around these limits.
2. When recording an incident, link the correct station and booking, and describe clearly what you observed.
3. A ticket handled by staff does not mean the driver has been refunded.
4. If you find you can see data outside your assignment, tell the station owner or a ChargeOps administrator so the assignment can be checked.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Connector/chargepoint-connector-invariants-t17.md | Sections 1-3
-- Source: docs/ChargeOps/Charge Point/api_design_document_chargepoint_connector_admin_apis.md | Sections 1-2
-- Source: docs/ChargeOps/Booking/01-backend-design.md | Section 7
INSERT INTO chargeops_legal_seed VALUES (
'station-equipment-operation-policy','OPERATIONAL_REGULATION','OWNER',
'Quy định quản lý trụ sạc, cổng sạc và bảo trì','ChargeOps · Thiết bị',
'Phân cấp thiết bị, tương thích AC/DC, công suất từng cổng, trạng thái cấp thiết bị/vận hành và xử lý bảo trì.',
$document$# Quy định quản lý trụ sạc, cổng sạc và bảo trì

> Phạm vi: Ràng buộc thiết bị trong Vault và thiết kế xử lý booking khi bảo trì. Trạng thái mô phỏng không phải chứng nhận thiết bị hoặc bằng chứng đo điện thực tế.

## 1. Phân cấp và định danh
Trạm gồm các trụ sạc; mỗi trụ có cổng sạc trực thuộc. Mã trụ/cổng xác định thiết bị trong phạm vi quản lý. Chủ trạm duy trì thông tin và hướng dẫn QR đúng cổng, không hoán đổi mã khiến tài xế nhận nhầm vị trí.

Phê duyệt trạm, cấp license và kích hoạt thiết bị là các bước khác nhau. Có license không có nghĩa mọi trụ/cổng đã sẵn sàng nhận tài xế.

## 2. Cấu hình phần cứng
Theo T17, công suất một cổng trong khoảng 3–360 kW. Nếu khai báo công suất tối đa của trụ, giá trị trong khoảng 3–720 kW và không nhỏ hơn công suất từng cổng thuộc trụ. Quy tắc này so sánh từng cổng với trụ, không tự đổi thành tổng công suất mọi cổng khi mô hình chưa quy định.

TYPE2 tương ứng AC; CCS2, CHAdeMO và GB/T tương ứng DC trong mô hình dự án. Loại đầu, dòng điện và công suất phải nhất quán. Những trường phần cứng bị khóa theo vòng đời không được thay đổi như cập nhật tên hiển thị.

## 3. Phân biệt trạng thái
Trạng thái cấp/kích hoạt của trụ khác trạng thái vận hành. Trụ có trạng thái vận hành AVAILABLE, OFFLINE hoặc MAINTENANCE. Cổng có runtime AVAILABLE, IN_USE hoặc OFFLINE; không dùng FAULTED hoặc MAINTENANCE như một giá trị runtime của cổng khi enum không hỗ trợ.

License hết hạn không tự đặt cổng OFFLINE hoặc trụ MAINTENANCE. Cổng AVAILABLE cũng không thay thế điều kiện license và phê duyệt trạm.

## 4. Bảo trì và sự cố
Cập nhật lịch, giá hoặc bảo trì thông thường phải xét booking đã bán và bảo toàn giá đã chốt. Sự cố khẩn cấp xử lý riêng, có lý do, lịch sử và danh sách booking bị ảnh hưởng; không ép qua bảo trì thông thường đang bị chặn.

Trạm không phục vụ được phải phối hợp xác minh để xử lý booking, không mặc định tự đổi khách sang cổng khác. Lỗi trạm xác nhận trong MVP có thể hoàn đủ giá gói, kể cả giữa phiên.

## 5. Giới hạn dữ liệu
Công suất danh định, trạng thái logic và dữ liệu phiên mô phỏng không chứng minh lượng điện tài xế thực nhận. Không sử dụng các giá trị đó như chứng nhận an toàn hoặc cam kết hiệu suất thiết bị.

## Căn cứ nghiệp vụ
- ChargeOps Vault — Connector/chargepoint-connector-invariants-t17: mục 1–3, giới hạn công suất từng cổng và tương thích đầu sạc.
- Charge Point/api_design_document_chargepoint_connector_admin_apis: mục 1–2, phân cấp, trạng thái, cấp thiết bị.
- Booking/01-backend-design: mục 7, bảo trì và bảo vệ booking đã bán.$document$,
'4.9.0','vi');

-- English translation of station-equipment-operation-policy; same content revision as the Vietnamese source.
INSERT INTO chargeops_legal_seed VALUES (
'station-equipment-operation-policy-en',
'OPERATIONAL_REGULATION',
'OWNER',
'Station Equipment Operation and Maintenance Policy',
'ChargeOps · Station equipment',
'Equipment hierarchy, connector power and type constraints, status distinctions, maintenance, and limits of simulated readings.',
$document$# Station Equipment Operation and Maintenance Policy

> Scope: These rules summarize ChargeOps equipment constraints in the Vault and the booking design for maintenance. Logical or simulated status is not a safety certification or a measurement of actual power delivery. This document does not confirm that every described screen or workflow is deployed.

## 1. Equipment hierarchy and identifiers

A station contains charge points, and each charge point contains its own connectors. Charge point and connector codes identify equipment within the management scope. Owners maintain equipment details and provide the QR code for the correct connector; do not swap codes in a way that could make a Driver identify the wrong location.

Station approval, license validity, and equipment activation are separate steps. Having a license does not mean every charge point or connector is ready to serve Drivers.

## 2. Hardware configuration

Under T17, a connector's declared power must be between **3 and 360 kW**. If a charge point's maximum power is declared, it must be between **3 and 720 kW** and must not be lower than the declared power of any connector attached to that charge point. This rule compares each connector with the charge point; it does not imply a total across all connectors where the domain model has not defined one.

In the project model, TYPE2 corresponds to AC; CCS2, CHAdeMO, and GB/T correspond to DC. Connector type, current, and power must be consistent. Hardware fields that are immutable under the equipment lifecycle cannot be changed like a display name.

## 3. Distinguishing equipment states

Provisioning or activation status is different from operational status. A charge point has an operational status of **AVAILABLE**, **OFFLINE**, or **MAINTENANCE**. A connector has a runtime status of **AVAILABLE**, **IN_USE**, or **OFFLINE**. Do not use **FAULTED** or **MAINTENANCE** as connector runtime values when the enum does not support them.

An expired license does not automatically set a connector to **OFFLINE** or a charge point to **MAINTENANCE**. A connector marked **AVAILABLE** does not replace the station approval and license requirements.

## 4. Maintenance and incidents

Schedule, price, or routine maintenance changes must account for bookings already sold and preserve prices already committed to those bookings. An emergency incident is handled separately, with a reason, history, and a list of affected bookings; it must not be forced through a routine maintenance operation that is blocked.

If a station cannot serve a Driver, coordinate verification and booking handling; do not assume the Driver is automatically moved to another connector. A station failure confirmed under the MVP may qualify for a full package-price refund, including a failure during a session.

## 5. Limits of the data

Declared power, logical equipment status, and simulated session data do not prove how much electricity a Driver actually received. Do not present them as equipment safety certification or a performance guarantee.

## Business references
- ChargeOps Vault: Connector/chargepoint-connector-invariants-t17, sections 1–3, connector power limits and connector compatibility.
- ChargeOps Vault: Charge Point/api_design_document_chargepoint_connector_admin_apis, sections 1–2, equipment hierarchy, status, and provisioning.
- ChargeOps Vault: Booking/01-backend-design, section 7, maintenance and protection of sold bookings.
$document$,
'4.9.0',
'en'
);

-- Source: docs/ChargeOps/Booking/01-backend-design.md | Sections 2, 6, 7
-- Source: docs/ChargeOps/Booking/34-owner-simulator-finance-policy-and-root-refactor.vi.md
-- Source: docs/ChargeOps/Booking/54-bkg-064-owner-finance-ledger-and-simulator-summary.vi.md
-- Source: docs/ChargeOps/Knowledge/Published/refund-attempts-and-owner-ledger.vi.md
-- Retired in legal-2026-11-28-r1: owner-payout-and-adjustment-policy duplicated refund-attempts-and-owner-ledger-policy.
-- Flyway V73 deactivates it on existing databases; fresh databases never create it.

-- Published source: docs/ChargeOps/Knowledge/Published/booking-and-payment-en-version.md
INSERT INTO chargeops_legal_seed VALUES (
'payment-reconciliation-policy-en',
'OPERATIONAL_REGULATION',
'ALL',
'Booking and Payment Policy',
'ChargeOps · Payment',
'The package price, the 10-minute hold, when a booking is confirmed, and how short, excess or late payments are handled.',
$document$# Booking and Payment Policy

> **Final-year project demo.** Payments run in a test environment (SePay Test Mode or the built-in simulator). The system blocks connections to real payment environments, so no real money is transferred.

This document explains the package price, the 10-minute hold, when a booking is confirmed, and how short, excess or late payments are handled. Examples use the default settings and Vietnam time.

## Quick summary

- Prepay the full time-package price. No deposit, no wallet top-up, no fee or commission.
- A booking is held for **10 minutes from when you tap Book**. Retrying payment does not add time.
- A booking is only secured once the app shows "Confirmed".
- Short, excess, late or mismatched payments are reconciled separately.

## 1. The package price

1. You buy the use of one connector for a period of time. The package price is not an invoice based on measured kWh.
2. Viewing a price does not hold the connector or the price. When you tap Book, the system recalculates the price. If the price or policy has changed since you viewed it, you must agree again.
3. When the booking is created, its price is fixed for that booking.
4. The station owner's license fee is a separate matter between the owner and ChargeOps and is not added to your price.

## 2. The 10-minute hold

1. A new booking shows "Pending" and is held for 10 minutes from creation.
2. Generating a new payment code or retrying payment does not extend this hold.
3. Example: created at 08:50, so the hold ends at 09:00. A payment confirmed at 08:59 is in time; at 09:00 the hold has expired.
4. If payment is not confirmed in time, the booking becomes "Hold expired" and the connector is released.

## 3. When a booking is confirmed

1. A booking becomes "Confirmed" when the system receives a valid payment: the right amount, the right reference and within the hold.
2. A payment provider's success page, or returning to the app, does not prove the booking is confirmed. Check the status in the app.
3. The first confirmation time is recorded, and the full-refund deadline for cancellation is calculated from it. Repeated notices do not reset these times.

## 4. Short, excess, late or mismatched payments

1. Several short payments are not added up to confirm a booking.
2. An excess payment is not trimmed to confirm a booking.
3. A mismatched or late payment is stored for separate reconciliation and does not reactivate an expired or cancelled booking.
4. A repeated notice for the same transaction is not counted twice. Two transfers with different references are two separate payments.
5. Example: a 120,000 VND booking has been paid correctly, then another 120,000 VND arrives. The second payment is not applied to the booking; it is reconciled separately and there is no promise of an automatic return.

## 5. Two different 10-minute deadlines

1. The **payment hold** starts when you **tap Book**: if it runs out, the booking expires.
2. The **full-refund deadline** starts when **payment is confirmed**, and is never later than the start time.
3. Example: created at 08:50, confirmed at 08:58, starting at 11:00. The hold ends at 09:00. The full-refund deadline is 09:08. The two are never added together.$document$,
'legal-2026-11-28-r2','en');

-- Published source: docs/ChargeOps/Knowledge/Published/cancellation-and-refunds-en-version.md
INSERT INTO chargeops_legal_seed VALUES (
'cancellation-and-refund-policy-en',
'OPERATIONAL_REGULATION',
'ALL',
'Cancellation and Refund Policy',
'ChargeOps · Cancellation and refunds',
'Cancellation cases, the full-refund deadline, timing examples, and why cancelled is not the same as refunded.',
$document$# Cancellation and Refund Policy

This document explains when a driver is refunded after cancelling, how the deadline is calculated, and why "cancelled" is not the same as "refunded". Examples use the default settings; each booking's deadlines are shown in its booking details.

## Summary of cases

- Cancel while the booking is "Pending" (not paid yet): no cost.
- Cancel before the full-refund deadline: **100%** of the package price is refunded.
- Cancel after the full-refund deadline but before the check-in deadline: **0%** refund.
- Miss check-in (no-show): **0%** refund.
- Already checked in or charging: cannot cancel; ending early is not refunded.
- Confirmed station failure: **100%** refund through the incident process, not the cancel button.

## 1. The full-refund deadline

1. The full-refund deadline is the **earlier** of: 10 minutes after payment is confirmed, and the booked start time.
2. A cancellation the server receives **before** this deadline is refunded 100%. At or after the deadline, the refund is 0%.
3. Example 1: payment confirmed at 08:58, session starts at 11:00. The deadline is 09:08. Cancelling at 09:07 refunds 100%; at 09:08 it refunds 0%.
4. Example 2: payment confirmed at 10:55, session starts at 11:00. The deadline is 11:00, because the start time comes before 11:05.
5. The deadline is fixed when payment is confirmed. Later changes to system settings do not extend or shorten an existing booking's deadline.
6. There is no 50% refund and no refund for unused minutes.

## 2. Confirming the refund amount again

1. Before cancelling, the app shows how much will be refunded so you can agree.
2. If the amount changes in the meantime (for example, you tap right as the deadline passes), the booking is **not cancelled**. The app shows the new amount and asks you again.
3. The system never cancels at 0% when you have just agreed to 100%.

## 3. Cancelled is not the same as refunded

1. A successful cancellation means the booking is closed and the connector is released.
2. The refund has its own status in the booking details. It may still be in progress after the booking is cancelled.
3. The demo uses a test environment, so "refund succeeded" does not mean real money reached your account.

## 4. Frequently asked questions

**I tapped Cancel before the deadline, but the network was slow and the server received it afterwards. What happens?** Deadlines follow the time the server receives the request, so the refund amount may change. The app will ask you again before cancelling.

**My support ticket is closed. Have I been refunded?** Not necessarily. Check the refund status in the booking details.

**The station is broken. Should I tap Cancel?** No. Send a support ticket in the "Charging Issue" category. Change-of-mind cancellation only refunds within the deadline in section 1.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Knowledge/Published/check-in-and-no-show-en-version.md
INSERT INTO chargeops_legal_seed VALUES (
'qr-check-in-and-no-show-policy-en',
'OPERATIONAL_REGULATION',
'ALL',
'Check-in, No-show and Session End',
'ChargeOps · Check-in',
'When you can check in, how to scan the QR code, when a booking is a no-show, and how a session ends.',
$document$# Check-in, No-show and Session End

This document explains when a driver can check in, how to scan the QR code, when a booking counts as a no-show, and how a charging session ends. Times in examples are Vietnam time.

## Quick summary

- Check in from **the start time** until **before the end time minus 15 minutes**.
- Scan the QR code, then confirm. Scanning alone is not a check-in.
- Miss check-in: the booking is cancelled as a no-show, with a 0% refund.
- Arriving late does not extend the session. The session ends automatically at the end time.

## 1. When you can check in

1. Only a "Confirmed" booking (paid successfully) can be checked in.
2. The check-in window opens at the start time and closes **before** the end time minus 15 minutes.
3. Example for 14:00–15:00: check in from 14:00 until before 14:45; at exactly 14:45 it is closed.
4. Example for a 30-minute session from 14:00 to 14:30: you only have the first 15 minutes, from 14:00 until before 14:15.
5. The server's clock decides, not your phone's clock.

## 2. Scanning and confirming

1. Scan the QR code on **the exact connector you booked**. The app shows a preview with your station, connector and time.
2. Check the details, then confirm. The server checks the booking, connector, time window and code before recording the check-in.
3. Check-in codes expire. If a code has expired or has already been used, scan the correct connector's code again.
4. Do not share codes and do not use another connector's code to get around the checks.

## 3. No-show and late arrival

1. If a "Confirmed" booking is not checked in by the check-in deadline, it becomes "Cancelled" for a no-show. Normally the refund is 0%.
2. A no-show does not remove your right to report an incident. If a station failure is confirmed later, you still get a 100% refund of the package price.
3. Arriving late does not move the end time, does not extend the time you bought, and does not refund the time lost.

## 4. During and after the session

1. After check-in, the booking can no longer be cancelled for a refund.
2. The session ends automatically at the end time. Ending early does not refund the remaining time.
3. If something goes wrong during the session, report it with a support ticket. The station stops the session safely first, and money decisions come afterwards. Stopping a session or closing a ticket does not mean a refund has been paid.
4. Charger and session states in the demo are simulated.

## 5. Deadlines are fixed per booking

1. The check-in deadline, price and other deadlines are fixed when the booking is created.
2. Later changes to system settings do not extend or shorten existing bookings.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Knowledge/Published/station-failure-and-responsibility-en-version.md
INSERT INTO chargeops_legal_seed VALUES (
'station-incident-and-support-policy-en',
'OPERATIONAL_REGULATION',
'ALL',
'Station Incidents and Who Handles Them',
'ChargeOps · Support',
'Who does what when a station fails, when a ticket can be escalated, and when the driver gets a 100% refund.',
$document$# Station Incidents and Who Handles Them

This document applies to drivers, station staff, station owners and ChargeOps administrators. It explains who does what when a station fails, and when the driver is refunded.

## Summary: who does what

- **Driver**: sends a support ticket for the affected booking.
- **Station staff**: check and record the technical condition.
- **Station owner**: decides whether it is a station failure.
- **ChargeOps administrator**: only reviews escalated tickets, and may decide the driver is refunded even if the owner disagrees.
- **Outcome**: a confirmed station failure gives the driver a 100% refund of the package price.

## 1. Reporting an incident

1. The driver sends a support ticket in the "Charging Issue" category, linked to the booking, describing what happened.
2. If the equipment looks unsafe (heat, smoke, sparks), stop charging, step away and tell someone at the station first. Refunds are handled afterwards through the support ticket.
3. For a booking that has not been checked in, the driver should not use change-of-mind cancellation instead of reporting, because that only refunds within the cancellation deadline.

## 2. Station staff

1. Staff assigned to the station check the equipment and record a technical finding on the ticket.
2. A technical finding is information only. Staff do not decide responsibility, grant refunds or retry refunds.

## 3. Station owner

1. The owner reviews tickets on the "Support" page and decides whether to accept a station failure.
2. The owner should reply within 24 hours of the driver's last message.
3. The owner can still accept a station failure after the ticket has been escalated. While an administrator is reviewing the ticket, the station may be temporarily unable to add new technical findings.

## 4. Escalating to an administrator

The driver can ask a ChargeOps administrator to review the ticket when:

- the station has not replied 24 hours after the driver's last message; or
- the station concluded it was not an equipment fault and the driver disagrees.

The administrator can return the ticket to the station, close it with a reason, or decide the driver is entitled to a refund. If the administrator finds there is not enough evidence, no new refund is created, and any refund that already exists stays in place. Administrators only make money decisions inside the specific escalated ticket; there is no platform-wide refund approval queue.

## 5. Refunds for a confirmed station failure

1. The driver gets a 100% refund of the package price, even if the failure happened mid-session or after the booking was marked as a no-show.
2. There is no refund for the remaining time only, and each booking is refunded at most once.
3. The booking must have a valid payment. Excess, late or mismatched payments are reconciled separately.
4. Confirming a station failure and moving the money are two separate steps. The refund status is tracked separately (see "Refunds and the Station Owner Ledger").
5. A closed ticket does not mean the refund has been paid.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Knowledge/Published/refund-attempts-and-owner-ledger.vi.md
INSERT INTO chargeops_legal_seed VALUES (
'refund-attempts-and-owner-ledger-policy',
'OPERATIONAL_REGULATION',
'OWNER',
'Hoàn tiền và sổ đối soát của chủ trạm',
'ChargeOps · Tài chính',
'Trạng thái của khoản hoàn, khi nào được bấm thử lại và cách đọc các con số ở trang Tài chính & Hoàn tiền.',
$document$# Hoàn tiền và sổ đối soát của chủ trạm

> **Bản demo đồ án tốt nghiệp.** Thu và hoàn tiền chạy trên môi trường thử nghiệm. Kết quả "thành công" không chứng minh tiền thật đã được chuyển. Không có ví và không có chi trả doanh thu cho chủ trạm.

Văn bản này giải thích các trạng thái của một khoản hoàn, khi nào chủ trạm được bấm thử lại, và cách đọc các con số ở trang "Tài chính & Hoàn tiền".

## Tóm tắt nhanh

- Một khoản hoàn có hai lớp: **nghĩa vụ hoàn** (phải hoàn bao nhiêu) và **các lần thử hoàn** (mỗi lần hệ thống thực hiện).
- Một lần thử thất bại không xóa nghĩa vụ. Khoản đó vẫn ở trạng thái "Đang chờ xử lý".
- Chủ trạm bấm "Thử lại" khi hệ thống cho phép. Không có thử lại tự động.
- Thu ròng ghi nhận bằng tổng thu ghi nhận trừ đã hoàn trả. Đây không phải tiền rút được.

## 1. Khi nào phát sinh nghĩa vụ hoàn

1. Tài xế hủy do đổi ý trước hạn được hoàn 100%.
2. Lỗi trạm được chủ trạm nhận, hoặc được Quản trị viên ChargeOps xác định trong phiếu đã chuyển lên.
3. Nghĩa vụ hoàn chỉ dựa trên khoản thanh toán hợp lệ đã áp vào lượt đặt. Hệ thống có thể báo "chưa sẵn sàng" khi khoản thanh toán chưa đủ căn cứ.

## 2. Các trạng thái

1. **Nghĩa vụ hoàn** có hai trạng thái: "Đang chờ xử lý" (chưa hoàn xong) hoặc "Hồ sơ hoàn tất" (đã hoàn thành công).
2. **Mỗi lần thử hoàn** có ba trạng thái: đang thực hiện, thành công hoặc thất bại. Bạn xem trong "Lịch sử lần thử hoàn tiền".
3. Một lần thử thất bại không làm mất nghĩa vụ. Khoản đó vẫn chờ xử lý.
4. Hủy lượt đặt, nhận lỗi trạm hay đóng phiếu thành công đều chưa chứng minh khoản hoàn đã hoàn tất.

## 3. Thử lại

1. Hệ thống tự thực hiện lần hoàn đầu tiên.
2. Khi lần trước đã thất bại rõ ràng, chủ trạm của đúng trạm có thể bấm "Thử lại".
3. Khi lần trước đang thực hiện hoặc chưa rõ kết quả, nút thử lại bị khóa để tránh hoàn hai lần.
4. Nhân viên trạm không thử lại được. Quản trị viên không ghi tay kết quả chuyển tiền.

## 4. Đọc các con số

- **Tổng thu ghi nhận**: tiền gói đã thu và khớp với giá gói. Khoản thiếu, dư, đến trễ hoặc không khớp không tính vào đây.
- **Đã hoàn trả**: chỉ gồm các khoản hoàn đã thành công.
- **Nghĩa vụ hoàn chờ**: hiển thị riêng và chưa trừ vào thu ròng.
- **Thu ròng ghi nhận**: tổng thu ghi nhận trừ đã hoàn trả, trong cùng bộ lọc.
- Sổ này không phải số dư ví và không rút được.
- Mỗi lượt đặt được ghi cho chủ trạm tại thời điểm đặt. Nếu trạm đổi chủ sau đó, số liệu cũ không chuyển sang chủ mới.

## 5. Chống hoàn trùng

1. Phần đã hoàn thành công không bị hoàn lại lần nữa.
2. Bấm lặp hoặc gửi lại yêu cầu không tạo khoản hoàn thứ hai.
3. Khoản tiền dư chưa áp vào lượt đặt được đối soát riêng, không nằm trong nghĩa vụ hoàn giá gói, và không có cam kết tự động trả lại.$document$,
'legal-2026-11-28-r2','vi');

-- Source: docs/ChargeOps/Knowledge/Published/refund-attempts-and-owner-ledger-en-version.md
INSERT INTO chargeops_legal_seed VALUES (
'refund-attempts-and-owner-ledger-policy-en',
'OPERATIONAL_REGULATION',
'OWNER',
'Refunds and the Station Owner Ledger',
'ChargeOps · Finance',
'Refund states, when the owner can retry, and how to read the figures on the Finance & Refunds page.',
$document$# Refunds and the Station Owner Ledger

> **Final-year project demo.** Collections and refunds run in a test environment. A "successful" result does not prove that real money was transferred. There is no wallet and no revenue payout for station owners.

This document explains the states of a refund, when the owner can press Retry, and how to read the figures on the "Finance & Refunds" page.

## Quick summary

- A refund has two layers: the **refund obligation** (how much must be refunded) and the **refund attempts** (each time the system tries).
- A failed attempt does not remove the obligation. The refund stays "Pending".
- The owner presses "Retry" when the system allows it. There are no automatic retries.
- Net recorded revenue equals gross recorded revenue minus total refunded. It is not money you can withdraw.

## 1. When a refund obligation is created

1. A driver cancels for a change of mind before the full-refund deadline.
2. A station failure is accepted by the owner, or decided by a ChargeOps administrator in an escalated ticket.
3. The obligation is based only on a valid payment applied to the booking. The system may report "not ready" when the payment does not yet support a refund.

## 2. States

1. A **refund obligation** is either "Pending" (not finished) or "Completed records" (refunded successfully).
2. Each **refund attempt** is in progress, succeeded or failed. You can see attempts in "Refund Attempt History".
3. A failed attempt does not remove the obligation. The refund is still pending.
4. A successful cancellation, an accepted station failure or a closed ticket does not prove the refund is complete.

## 3. Retrying

1. The system makes the first refund attempt automatically.
2. When the previous attempt has clearly failed, the owner of that station can press "Retry".
3. While the previous attempt is still in progress or its result is unknown, Retry is locked to avoid refunding twice.
4. Station staff cannot retry. Administrators do not record money transfers by hand.

## 4. Reading the figures

- **Gross recorded revenue**: package payments collected that match the package price. Short, excess, late or mismatched payments are not counted.
- **Total refunded**: only refunds that succeeded.
- **Pending obligations**: shown separately and not yet deducted from net.
- **Net recorded revenue**: gross recorded revenue minus total refunded, within the same filter.
- The ledger is not a wallet balance and cannot be withdrawn.
- Each booking is recorded for the owner at the time it was booked. If the station changes owner later, past figures do not move to the new owner.

## 5. No double refunds

1. An amount already refunded successfully is never refunded again.
2. Pressing twice or resending a request does not create a second refund.
3. Excess money not applied to a booking is reconciled separately, is not part of the package refund, and is not promised to be returned automatically.$document$,
'legal-2026-11-28-r2','en');

-- Source: docs/ChargeOps/Knowledge/Published/faq-and-glossary.vi.md
INSERT INTO chargeops_legal_seed VALUES (
'booking-faq-and-glossary',
'OPERATIONAL_REGULATION',
'ALL',
'Câu hỏi thường gặp về đặt chỗ',
'ChargeOps · FAQ',
'Giải đáp nhanh các thắc mắc hay gặp và giải nghĩa các trạng thái lượt đặt trong ứng dụng.',
$document$# Câu hỏi thường gặp về đặt chỗ

Giải đáp nhanh các thắc mắc hay gặp, kèm bảng giải nghĩa các trạng thái bạn thấy trong ứng dụng. Quy định đầy đủ nằm trong "Điều khoản dịch vụ" và các quy định về thanh toán, hủy và check-in.

## Câu hỏi thường gặp

**Hai mốc 10 phút có giống nhau không?** Không. Hạn giữ chỗ tính từ lúc bạn bấm đặt; quá hạn mà chưa thanh toán thì lượt đặt hết hạn. Hạn hoàn đủ khi hủy tính từ lúc thanh toán được xác nhận, và không muộn hơn giờ bắt đầu.

**Đến muộn hoặc rút sạc sớm có được hoàn phần chưa dùng không?** Không. Giờ kết thúc giữ nguyên, và giá gói không giảm theo thời gian chưa dùng.

**Tôi có thể check-in đến khi nào?** Đến trước giờ kết thúc trừ 15 phút. Phiên 14:00–15:00 thì phải check-in trước 14:45.

**Trạm hỏng thì làm gì?** Gửi phiếu hỗ trợ loại "Sự cố sạc pin" cho lượt đặt đó, đừng bấm hủy do đổi ý. Nếu lỗi trạm được xác nhận, bạn được hoàn 100% giá gói.

**Trạm không trả lời phiếu của tôi?** Sau 24 giờ kể từ tin nhắn gần nhất của bạn, bạn có thể yêu cầu Quản trị viên ChargeOps xem xét. Bạn cũng làm được điều này khi không đồng ý với kết luận "không phải lỗi thiết bị" của trạm.

**Nhân viên đã ghi "Lỗi phía trạm", hoặc phiếu đã đóng, tôi được hoàn chưa?** Chưa chắc. Kết luận của nhân viên chỉ là thông tin kỹ thuật; chủ trạm hoặc Quản trị viên mới là người quyết định. Hãy xem trạng thái khoản hoàn trong chi tiết lượt đặt.

**Vì sao ứng dụng bắt tôi xác nhận lại khi hủy?** Vì số tiền được hoàn đã thay đổi trong lúc bạn bấm, thường là do vừa qua hạn hoàn đủ. Lượt đặt chưa bị hủy cho đến khi bạn xác nhận lại.

**Trang thanh toán báo thành công rồi, sao lượt đặt vẫn "Chờ xác nhận"?** Lượt đặt chỉ được xác nhận khi máy chủ nhận được khoản thanh toán hợp lệ. Hãy chờ vài giây rồi tải lại; nếu quá hạn giữ chỗ, khoản tiền sẽ được đối soát riêng.

**Tôi có bị trừ tiền thật không?** Không. Bản demo dùng môi trường thanh toán thử nghiệm.

## Giải nghĩa trạng thái lượt đặt

- **Chờ xác nhận**: lượt đặt đã tạo, đang chờ thanh toán trong 10 phút giữ chỗ.
- **Đã xác nhận**: đã thanh toán thành công, cổng được giữ cho bạn.
- **Đã check-in**: bạn đã check-in tại cổng.
- **Đang sạc**: phiên sạc đang chạy.
- **Hoàn thành**: phiên đã kết thúc.
- **Đã hủy**: lượt đặt bị hủy, do bạn hủy hoặc do vắng mặt. Lý do hủy hiện trong chi tiết lượt đặt.
- **Hết hạn giữ chỗ**: quá 10 phút mà thanh toán chưa được xác nhận.

## Thuật ngữ khác

- **Giá gói**: số tiền trả trước cho một khoảng thời gian dùng cổng sạc.
- **Hạn hoàn đủ**: mốc cuối cùng để hủy do đổi ý mà vẫn được hoàn 100%.
- **Hạn check-in**: mốc cuối để check-in, mặc định là giờ kết thúc trừ 15 phút.
- **Vắng mặt**: không check-in trước hạn check-in.
- **Lỗi trạm**: sự cố do trạm hoặc thiết bị, được chủ trạm nhận hoặc Quản trị viên xác định.
- **Nghĩa vụ hoàn**: khoản tiền phải hoàn cho bạn; trạng thái của nó là "đang chờ xử lý" hoặc "hoàn tất".
- **Sổ đối soát**: bảng ghi tiền thu và tiền hoàn của chủ trạm; không phải ví và không rút được.$document$,
'legal-2026-11-28-r2','vi');

-- Source: docs/ChargeOps/Knowledge/Published/faq-and-glossary-en-version.md
INSERT INTO chargeops_legal_seed VALUES (
'booking-faq-and-glossary-en',
'OPERATIONAL_REGULATION',
'ALL',
'Booking FAQ',
'ChargeOps · FAQ',
'Quick answers to common questions and a guide to the booking statuses in the app.',
$document$# Booking FAQ

Quick answers to common questions, plus a guide to the statuses you see in the app. The full rules are in the "Terms of Service" and the payment, cancellation and check-in policies.

## Frequently asked questions

**Are the two 10-minute deadlines the same?** No. The payment hold starts when you tap Book; if you have not paid when it runs out, the booking expires. The full-refund deadline for cancelling starts when your payment is confirmed, and is never later than the start time.

**If I arrive late or unplug early, am I refunded for the unused time?** No. The end time stays the same and the package price does not drop for unused time.

**Until when can I check in?** Until before the end time minus 15 minutes. For a 14:00–15:00 session, check in before 14:45.

**What should I do if the station is broken?** Send a support ticket in the "Charging Issue" category for that booking instead of cancelling for a change of mind. If a station failure is confirmed, you get a 100% refund of the package price.

**The station is not replying to my ticket.** 24 hours after your last message, you can ask a ChargeOps administrator to review it. You can also do this if you disagree with the station's "not an equipment fault" conclusion.

**Staff recorded "Station failure", or my ticket is closed. Have I been refunded?** Not necessarily. A staff finding is only technical information; the station owner or an administrator makes the decision. Check the refund status in the booking details.

**Why does the app ask me to confirm my cancellation again?** Because the refund amount changed while you were tapping, usually because the full-refund deadline just passed. The booking is not cancelled until you confirm again.

**The payment page said success, so why is my booking still "Pending"?** A booking is only confirmed when the server receives a valid payment. Wait a few seconds and refresh; if the hold has already expired, the payment is reconciled separately.

**Will I be charged real money?** No. The demo uses a test payment environment.

## Booking statuses

- **Pending**: the booking is created and waiting for payment within the 10-minute hold.
- **Confirmed**: payment succeeded and the connector is held for you.
- **Checked in**: you have checked in at the connector.
- **Charging**: the charging session is running.
- **Completed**: the session has ended.
- **Cancelled**: the booking was cancelled, either by you or as a no-show. The reason is shown in the booking details.
- **Hold expired**: payment was not confirmed within 10 minutes.

## Other terms

- **Package price**: the amount prepaid for a period of connector use.
- **Full-refund deadline**: the last moment to cancel for a change of mind and still get 100% back.
- **Check-in deadline**: the last moment to check in, by default the end time minus 15 minutes.
- **No-show**: not checking in before the check-in deadline.
- **Station failure**: a problem caused by the station or its equipment, accepted by the owner or decided by an administrator.
- **Refund obligation**: an amount that must be refunded to you; its status is pending or completed.
- **Reconciliation ledger**: the record of a station owner's collections and refunds; it is not a wallet and cannot be withdrawn.$document$,
'legal-2026-11-28-r2','en');

WITH applied AS (
    INSERT INTO legal_documents AS current_doc
        (slug, doc_type, target_audience, title, eyebrow, summary, content, version, locale)
    SELECT slug, doc_type, target_audience, title, eyebrow, summary, content, version, locale
    FROM chargeops_legal_seed
    ON CONFLICT (slug) DO UPDATE SET
        doc_type = EXCLUDED.doc_type,
        target_audience = EXCLUDED.target_audience,
        title = EXCLUDED.title,
        eyebrow = EXCLUDED.eyebrow,
        summary = EXCLUDED.summary,
        content = EXCLUDED.content,
        version = EXCLUDED.version,
        locale = EXCLUDED.locale,
        updated_at = transaction_timestamp(),
        updated_by = NULL -- system script, not the previous human editor
    WHERE ROW(current_doc.doc_type, current_doc.target_audience, current_doc.title,
              current_doc.eyebrow, current_doc.summary, current_doc.content,
              current_doc.version, current_doc.locale)
          IS DISTINCT FROM
          ROW(EXCLUDED.doc_type, EXCLUDED.target_audience, EXCLUDED.title,
              EXCLUDED.eyebrow, EXCLUDED.summary, EXCLUDED.content,
              EXCLUDED.version, EXCLUDED.locale)
    RETURNING slug
)
SELECT (SELECT count(*) FROM chargeops_legal_seed) AS catalog_documents,
       count(*) AS inserted_or_updated
FROM applied;

-- Report publication state. Existing inactive/deleted rows are NOT resurrected.
SELECT d.slug, d.doc_type, d.target_audience, d.version, d.is_active,
       d.effective_from, d.deleted_at
FROM legal_documents d JOIN chargeops_legal_seed s USING (slug)
ORDER BY d.doc_type, d.slug;
COMMIT;
