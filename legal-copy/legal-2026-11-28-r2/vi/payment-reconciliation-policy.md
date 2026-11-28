# Quy định đặt chỗ và thanh toán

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
3. Ví dụ: tạo lúc 08:50, xác nhận lúc 08:58, phiên bắt đầu 11:00. Hạn giữ chỗ là 09:00. Hạn hoàn đủ là 09:08. Hai mốc này không cộng dồn với nhau.
