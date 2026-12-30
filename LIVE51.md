# ROC Live 5.1

Bản thử cho NPC và mô phỏng có quyền sử dụng. Dùng cả `v5.lua` và thư mục dịch vụ từ cùng gói. Xem `README.md` trong ZIP để cài đặt và đọc trạng thái nút 5. Mã gốc cùng kết quả đánh giá lần trước nằm ở [Live 5](https://github.com/ron3huq/roc/tree/8b7c930c42e277783c8b12a34cbcc8a113625e64). Không nạp hai script cùng lúc.

## Đối chiếu bản ghi

Ghép 51 phần RAR, khớp CRC cuối. Video dài 24 phút 37 giây. Lấy mẫu 2 khung hình mỗi giây và xem kỹ một số đoạn có dấu hiệu đổi hướng hoặc đứng lâu. Cửa sổ quan sát đổi người, có lúc nhân vật ở sảnh hoặc đang tương tác. Hình ảnh đứng yên riêng lẻ không đủ để kết luận bị kẹt. Không đưa video, tên người chơi hay lịch sử chat thật vào bản phát hành.

| Mốc video | Quan sát | Cách kiểm tra |
|---|---|---|
| 01:36–02:00 | Live 5 hiện 2 dòng sau 1,44 giây. Cửa sổ người hỏi không hiện phản hồi. Chỉ một cổng MuMu được báo sẵn sàng | Tách các bước nhận, sinh, kiểm tra và gửi. Thử câu hỏi về việc nhận tin, cả khi lượt trước gửi thất bại. Kiểm tra các cổng do người dùng chỉ định |
| 16:48–17:14 | Survivor xoay trong dãy tủ máy chủ, tiến sát kệ sau khi đi qua PC xanh | Tạo vật cản mà bộ lập đường chưa nhìn thấy, thử hai phía, lối bị chặn và chuyển quyền |
| 19:20–19:47 | Beast trở lại khu vực giữa bàn PC và chậu cây | Thử tuần tra khi chỉ còn một bàn, đã quan sát từ lối đi, bị tường chắn hoặc hết giờ trước khi đến |
| 24:19–24:27 | Beast hướng vào tường cạnh cầu thang và đổi hướng | Kiểm tra lại vật cản bằng kích thước nhân vật và điểm tựa, không xóa cảnh báo khi gặp lại cùng tường |

Video không chứa nhật ký quyết định hoặc biên nhận gửi. Các lỗi dưới đây tái hiện được bằng mã và giả lập. Chưa xác định chính xác nhánh nào chạy ở từng khung hình trong video.

## Cách xử lý

```text
Vai và lượt → chủ chuyển động → WalkTo → kiểm tra đường và vật cản → Move
                                       ↳ hướng tránh ngắn → đo lại khoảng trống
Beast → quan sát → chọn vị trí tuần tra hoặc đuổi → xác nhận đến nơi
AutoHelp ↔ AutoHide → kiểm tra đe dọa, người bị bắt và vị trí pod

RBXGeneral → người nhận và lượt → hàng đợi → HTTP nội bộ → dữ kiện hoặc Qwen
                                                        ↓
Bộ nhớ đã gửi ← biên nhận mô phỏng hoặc API ← kiểm tra lại nội dung và phạm vi
```

- `Follow.WalkTo` dùng giá trị bán kính đã tính trong từng nhịp. Bản trước có phép cộng với chính hàm tính bán kính. Nếu máy lập đường cho đi thẳng nhưng kiểm tra thân người thấy tường, bản trước còn có thể chạy lại vòng lặp liên tục trước khi trả quyền xử lý.
- `Follow.Bypass` chọn cạnh vật cản theo hướng di chuyển và mục tiêu. Đo lại nền, vai, vent và hướng vừa thất bại. Có giới hạn 3 lần chọn trong 2,2 giây tại một khu vực. `Follow.CoastClear` chỉ giữ bước đang đi khi có chỗ đặt chân. Bỏ nhảy theo đồng hồ, đi mù 10 stud và bỏ qua tường vì tên có chữ door hay frame.
- Beast có thể quan sát PC từ lối đi khi thấy rõ trong 9 stud. Hoàn thành tuần tra cần kiểm tra vị trí thực. Đường dài có hạn thời gian theo khoảng cách và tốc độ. Điểm chưa tới được tạm hoãn riêng. Khi mất tiến triển, Beast xem lại mục tiêu nhìn thấy và khoảng trống. Việc đã tới một bàn không buộc quay sang bàn phím bên kia.
- AutoHide kiểm tra các hướng vừa bị chặn, hủy lệnh cũ khi không tìm được đường thay thế. AutoHelp giữ quyền né qua khoảng mất tầm nhìn ngắn, trả lại quyền cứu sớm khi an toàn, xóa trạng thái cũ khi đổi pod hoặc nhân vật. Giữ bộ xử lý tiếp xúc PC, thoát cửa, phím tắt và emote. Recorder và AutoHop vẫn thuộc bản riêng.
- Các câu hỏi xã giao ngắn không hủy chỉ vì bắt đầu theo một người. Lượt thay vai, đổi phiên, đổi người nhận và thông tin hành động lỗi thời vẫn bị loại. Dịch vụ và Luau phân biệt lỗi HTTP, gói cũ, sai phạm vi và lỗi gửi.
- Trên một yêu cầu mô phỏng kiểm tra xem tin hiện tại có tới hay không, Qwen3 4B Instruct 2507 hai lần sinh `yes i saw it`. Bộ kiểm tra của dịch vụ xem đó là lời kể chưa kiểm chứng và loại cả hai. Đã giới hạn ngoại lệ vào duy nhất một dòng xác nhận đúng tin công khai hiện tại. Câu kể đã thấy Beast, tin cũ hoặc tin riêng vẫn bị bác. Đã chạy lại qua Qwen thật, HTTP và Luau đến biên nhận mô phỏng. Không thay trọng số Qwen hoặc huấn luyện lại trên video.
- Kiểm tra riêng ZIP ở mốc `330de0f` trên main với script mới cho thấy dịch vụ cũ trả thiếu 7 trường gắn kết quả với lượt chat. Mốc này khác lần chạy Live 5 hiện trong video. Không chấp nhận phản hồi cũ thiếu phạm vi.

## Kết quả có thể chạy lại

| Mô phỏng Luau với cùng đầu vào | Live 5 | Live 5.1 |
|---|---:|---:|
| Nền phẳng, bán kính cố định | 32/32 | 32/32 |
| Bán kính được tính lại khi di chuyển | 0/32 | 32/32 |
| Bộ lập đường cho đi thẳng, thân người phát hiện vật cản | 4/32 | 32/32 |
| Câu xã giao khi đổi mục tiêu theo dõi, số dòng được xác nhận trong ca thử | 0/2 | 2/2 |

Mỗi nhóm di chuyển dùng 4 chủ điều khiển, 4 nhịp cập nhật từ 30 tới 120 ms và 2 hướng. Mã `WalkTo` thật chạy với cảm biến và bộ chấp hành giả lập, ngưỡng 250 lần lấy mục tiêu để phát hiện vòng lặp không nhường quyền. Bản mới đạt 96/96 trên nhóm lỗi tập trung này, không có nhịp đâm hoặc đảo trục quá 120 độ trong mô phỏng. Trong bài tất cả các lối đều bị chặn, 100 yêu cầu trong một giây tạo 70 lần gọi kiểm tra hướng, không tự nhảy. Chi phí vật lý thật còn phụ thuộc bản đồ và thiết bị.

Bộ kiểm tra gồm 110 bài Python cùng kiểm tra Luau và Node. Mô phỏng cửa thoát đạt 28/28, không đi ngược, và chạy 1.500 lần đổi trạng thái. Phát lại 26 đoạn log PC đều qua kiểm tra giữ tiếp xúc đến cuối đoạn. Điểm dừng của log không chứng minh máy đã hoàn tất. Bộ 30 tình huống phân loại vẫn đạt 30/30. Chưa có kiểm định mù cho chất lượng hội thoại tự do.

```bash
git show 8b7c930:v5 > /tmp/roc-live5.lua
python3 -B tests/regression51.py --baseline /tmp/roc-live5.lua
bash tests/run.sh
python3 -B tests/package.py
python3 -B tests/bridge.py --zip --real
python3 -B tests/bridge.py --zip --real --receipt
```

Cần Luau CLI, Python và Node. Hai lệnh cuối cần Ollama và model đã cài. Các tệp log riêng không nằm trong kho. Để phát lại, dùng `python3 -B tests/replay_pc.py THU_MUC_LOG`. Tắt dịch vụ và script mới, sau đó nạp lại cả gói tại [mốc Live 5](https://raw.githubusercontent.com/ron3huq/roc/8b7c930c42e277783c8b12a34cbcc8a113625e64/ROC_AI_60s.zip) nếu cần quay lại.

## Giới hạn

Chưa thử trực tiếp Windows, MuMu hay một trận Roblox. Không có số đo FPS thật, tỷ lệ bắt người hoặc tỷ lệ cứu thành công trên mọi bản đồ. [Tài liệu TextChannel](https://create.roblox.com/docs/reference/engine/classes/TextChannel#SendAsync) nêu chỉ tin do người dùng tự nhập và gửi mới được bảo đảm chuyển đi. Trạng thái SENT phản ánh biên nhận mà client nhận được. Không suy ra người khác đã thấy tin. Không gửi lại khi thiếu biên nhận, chuyển kênh thay thế hoặc vượt cơ chế riêng tư.
