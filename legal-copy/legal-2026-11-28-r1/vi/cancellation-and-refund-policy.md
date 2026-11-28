# Quy định hủy và hoàn tiền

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

**Trạm hỏng, tôi có nên bấm hủy không?** Không. Hãy gửi phiếu hỗ trợ loại "Sự cố sạc pin". Hủy do đổi ý chỉ được hoàn theo hạn ở mục 1.
