# Chính sách bảo mật dữ liệu ChargeOps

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

Phiên bản và ngày cập nhật hiện ở đầu văn bản này.
