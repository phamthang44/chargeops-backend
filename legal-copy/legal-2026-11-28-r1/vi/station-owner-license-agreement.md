# Thỏa thuận cấp phép & vận hành trạm sạc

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
2. Kỳ license và lượt đặt đã tạo giữ nguyên các điều kiện đã chốt lúc tạo.
