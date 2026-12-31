# ROC Classic 5.7

## Chọn bản

Chỉ nạp một script trong mỗi phiên. Hai bản ghi độc lập nằm trong **ROC_Classic_Recorders.zip**, kèm công cụ xem lại và phân tích. Gói **ROC_AI_60s.zip** có bản thường và dịch vụ chat cục bộ. Cả ba script dùng cùng bản sửa emote.

| Tệp trên nhánh classic57 | Di chuyển | Nơi lưu trong Workspace của Delta |
|---|---|---|
| classic56_record | Giữ điều khiển Classic ở commit 94076b1 | ROC_Classic56_auto và ROC_Classic56_manual |
| classic57_record | Classic 5.7 có các thay đổi bên dưới | ROC_Classic57_auto và ROC_Classic57_manual |
| v5 | Classic 5.7 | Không ghi |

Bản ghi tự chạy khi có quyền đọc ghi. Bấm **Manual** để tự chơi, **Mark** khi gặp lỗi, **Split** sau đó vài giây để lưu sang phần mới. **Auto** bật lại AutoFarm, AutoHelp và AutoHide. Dùng phím 8 để chọn lại người theo. Dữ liệu ở máy bạn. Mỗi thư mục giữ tối đa 96 phần, phần cũ nhất sẽ bị ghi đè. Xem CLASSIC.md trong ZIP bản ghi để biết cách mở lại đường đi và đọc báo cáo.

## Head và Worship

- Các emote Head và Tilt Head dùng Animator có sẵn trên nhân vật R6. Trình phát chờ tải đủ các lớp trước khi phát. Nếu lớp giữ tư thế bị ngắt, trình phát khôi phục lớp đó và giữ tiến độ của động tác đầu.
- Trong 22 emote V17, 19 emote có lớp giữ thân và tay chân. Head Stretch dùng riêng tư thế tay ở giây 2,15. Hai emote Robot giữ cử động thân gốc. Phím chỉnh tốc độ không làm chạy các lớp đang giữ tư thế.
- Ở **Moves** (bảng 12), ô 4 phát **Worship** và ô 5 phát **Worship 2**. Mỗi nút chạy một lần độc lập. Head Taunt ở bảng 7 vẫn còn.

## AutoFollow và Beast trong 5.7

- Người dẫn bị ngã thì chuyển tạm sang AutoFarm, giữ lựa chọn người dẫn. Đợi người đó đứng vững ít nhất 0,18 giây rồi bám lại. Việc bị kéo lê hoặc văng đi không được tính là đứng dậy. Người đã bị nhốt, người thoát và người đổi vai được xử lý riêng. Tác vụ né, cứu và thoát đang cần thiết vẫn được ưu tiên.
- Khi thiếu một vài lần cập nhật vận tốc, AutoFollow ước tính nhịp chạy từ thay đổi vị trí. Trước khi vượt bậu cửa sổ, rào hoặc ngưỡng thấp, cả hai vai kiểm tra khoảng trống, sàn đáp và mép hai bên. Khi đang nhảy, bộ điều khiển giữ hướng tới điểm đáp và bỏ đích cũ khi đã vượt qua. Vent và khoảng hẫng không phải đường tắt.
- Khi qua cửa, bộ tìm đường dùng hướng khung cửa và xét lần vừa đi qua để tránh chọn đường vòng quay ngược ngay. Beast kiểm tra đường đi tách biệt với tầm nhìn, cập nhật mục tiêu trong lúc đi tuần, ghi nhớ các khu vừa qua và giảm ưu tiên ngõ bí. Khi mục tiêu khuất, Beast dùng vị trí nhìn thấy gần nhất. Nếu hướng đón đầu vướng khung cửa, Beast thử hướng thẳng an toàn trước khi tìm đường vòng.
- Dịch vụ chat cục bộ vẫn ở 5.6 và dùng giao thức 2. Cách dùng máy tính và xác nhận thoát giữ theo Classic.

## Kiểm tra và giới hạn

Chạy bộ mô phỏng bằng `bash tests/run.sh`. Tạo lại hai bản ghi bằng `python3 -B recorder/build_classic.py` với Luau CLI và lịch sử Git có commit 94076b1. Trình tạo xác minh SHA-256 của bản gốc trước khi ghép emote và bộ ghi. Các kiểm thử kiểm tra cả hai tệp phát hành, ghi tự động và thủ công, xoay tệp, lỗi ghi, đổi vai, người dẫn ngã và đứng dậy, hướng đáp khi người dẫn quay lại và đường qua cửa.

Đây là kiểm thử ngoại tuyến. Để người khác thấy emote, máy chủ phải tạo Animator trên nhân vật và cho phép phát các hoạt ảnh tương ứng. Cần kiểm tra bằng tài khoản quan sát thứ hai trên máy chủ thử nghiệm, nhất là khi cầm búa, đổi vai hoặc hồi sinh. Chưa đo độ trễ và mức sử dụng tài nguyên trên thiết bị thật. Khi so sánh, nên dùng cùng bản đồ, cùng vai và cùng đoạn đường cho hai bản.
