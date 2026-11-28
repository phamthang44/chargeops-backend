# Hoàn tiền và sổ đối soát của chủ trạm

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
3. Khoản tiền dư chưa áp vào lượt đặt được đối soát riêng, không nằm trong nghĩa vụ hoàn giá gói, và không có cam kết tự động trả lại.
