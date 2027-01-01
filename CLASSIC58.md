# ROC Classic 5.8

## Chọn tệp

Chỉ nạp một tệp mỗi phiên. Trên nhánh classic58, **v5** là bản 5.8 dùng hằng ngày. **classic56** giữ nguyên di chuyển của 94076b1 với bản sửa Head và hai nút Worship. Cả hai đều không có bộ ghi. Gói ROC_AI_60s.zip chứa v5.lua và dịch vụ hội thoại cục bộ 5.6 dùng giao thức 2.

Nếu cần đối chiếu, **classic58_record** có cùng bộ điều khiển 5.8 và bảng ghi riêng. Auto lưu vào ROC_Classic58_auto, Manual lưu vào ROC_Classic58_manual bên trong Workspace. Manual tắt tự động và chat để bạn tự chơi. Bấm Mark khi thấy lỗi, đi tiếp vài giây rồi bấm Split. Các tệp ở máy bạn. Muốn đọc log, xem CLASSIC.md trong ROC_Classic_Recorders.zip.

## Nhật ký 5.7

Đã đọc 80.919 dòng trong 39 phần Auto và 10 phần Manual được cung cấp. Cùng một lần dừng có thể xuất hiện ở nhiều mẫu. Không tính các quãng bị nhốt, ngã hoặc giữ phím tương tác là lỗi dừng di chuyển.

| Tình huống | Dấu vết | Thay đổi trong 5.8 |
|---|---|---|
| Haunted Mansion | Có khoảng 263,75 giây Beast đứng yên và không tác vụ nào điều khiển. Nhãn search của 5.7 cũng được dùng khi chưa có tác vụ. | AutoFarm có thể tuần tra và đuổi khi chat tắt. Ghi thêm trạng thái vào nav.beastControl và sự kiện chuyển mục tiêu. |
| Airport | Trong 6,5 giây có 77 lần bộ điều khiển thử đi vào hướng đã bị loại. | Chọn một bước sang bên sau khi kiểm tra sàn và vật cản. Bỏ hướng cũ khi cần tính lại đường. |
| Nuclear Power Plant | Sau khi cả hai cửa mở, hai danh sách cần gạt đều trống. Có 240 mẫu đứng yên ở exit.select mà lệnh di chuyển đã hết hạn. | Nhớ vị trí tiếp cận theo từng cửa và bản đồ. Nếu cửa đã được xác nhận mở nhưng mất cần gạt, đi về lối vào. Nếu thiếu cả lịch sử, ước lượng lối vào từ vùng thoát và kiểm tra vật cản. Cửa đóng vẫn cần điểm tương tác hợp lệ. |

Trong các đoạn Survivor đủ điều kiện đo, có 2.765 lần hướng chạy tự động về 0 rồi trở lại trong dưới 26 ms. Chơi tay có một lần. Hai nhóm khác độ dài, vai trò từng thời điểm và tình huống nên không dùng số đếm này làm tỷ lệ cải thiện. Hướng bằng 0 cũng chưa chứng minh nhân vật đứng yên. Bản 5.7 thiếu dữ liệu công tắc chat và lý do chặn bộ điều khiển Beast nên chưa xác định được nguyên nhân duy nhất của lần đứng ở Haunted Mansion.

## Điều khiển

- Khi đang nhận hướng chạy hợp lệ, nhân vật hạn chế gửi thêm MoveTo. Ngay trước bước mô phỏng vật lý, nếu đầu vào về 0, bộ điều khiển kiểm tra lại quyền điều khiển, hướng và trạng thái. Thao tác tay, giữ phím, nhảy và lệnh đã hết hạn được ưu tiên.
- Beast có thể phát hiện mục tiêu về phía camera khi thân vẫn hướng vào lối cũ. Vẫn cần tầm nhìn thông. Nếu mất dấu, Beast có thể đổi sang mục tiêu nhìn thấy. Mục tiêu quay lại gần với đường đi thông có thể được đuổi lại sớm sau lần kẹt. Ở góc hẹp, Beast thử bước ngắn có sàn đỡ. Khi chơi free round, việc bật tắt chat không tự chuyển sang săn.
- Giữ các kiểm tra hiện có khi đổi vai, có người cần cứu, đang mở cửa, chờ đồng đội, đã tới máy tính hoặc đang trong pod. Hai nút Worship và phần Head dùng lại bản sửa 5.7.

## Tái hiện và kiểm tra

Dùng Luau CLI, Python, Node và kho có lịch sử Git. Chạy **bash tests/run.sh** để kiểm tra bộ điều khiển và các trường hợp hồi quy. **python3 tests/measure58.py THU_MUC** đọc hai thư mục ROC_Classic57_auto và ROC_Classic57_manual đã giải nén. Tệp tests/results/measure58.json chỉ chứa số liệu tổng hợp. Bản ghi gốc không đưa vào kho.

Trong bài thử chủ động chèn đầu vào bằng 0 và mô phỏng MoveTo xóa hướng, có 484 trên 1.800 khung mất hướng ở 5.7 và 0 trên 1.800 ở 5.8. Bộ kiểm tra cửa dùng hai trường hợp còn hoặc mất lịch sử vị trí cần gạt, kết quả lần lượt 0/2 và 2/2. Kiểm tra riêng chạy thật vòng lặp truy đuổi trong Luau với dịch vụ và môi trường giả lập. Xem tests/results/regression.txt để biết kết quả chi tiết.

Các số trên mô tả bài thử ngoại tuyến. Chưa chạy trong Roblox hay MuMu trên thiết bị thật. Chưa đo trực tiếp độ trễ, FPS, tốc độ bắt người hay kết quả thoát trong trận mới.
