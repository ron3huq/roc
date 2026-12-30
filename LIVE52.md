# ROC Live 5.2

Bản thử cho NPC và mô phỏng có quyền sử dụng. Gói `ROC_AI_60s.zip` có cả `v5.lua` và dịch vụ chat. Đóng dịch vụ cũ, giải nén sang thư mục riêng, giữ lại cấu hình cổng MuMu của bạn, chạy `Start_AI.bat` rồi chờ `ROC live 5.2` và `Ready`. Nạp `v5.lua` đúng một lần. Xem thêm `README.md` trong ZIP. Có thể quay lại [gói Live 5.1](https://raw.githubusercontent.com/ron3huq/roc/d3879aa21ee29b2e676939c374e6379ad9634d52/ROC_AI_60s.zip) bằng cách đổi cả hai thành phần cùng lúc.

## Đối chiếu video

Video mới dài 6 phút 50 giây, ghép từ 15 phần và kiểm tra CRC. Đã xem các đoạn lấy mẫu ở cả hai cửa sổ. Không kèm video hoặc nhật ký riêng của người chơi.

| Mốc | Quan sát được | Tình huống kiểm tra riêng |
|---|---|---|
| 00:15–00:45 | Beast quay lại cùng khu vực cạnh cầu thang | Đổi từ tuần tra sang đuổi, khuất tầm nhìn ở góc, điểm đón đầu bị khung cửa chặn |
| 02:30–02:55 | Survivor đổi hướng nhiều lần khi Beast áp sát rồi quay lại máy | Né đường cắt ngang, rẽ ở góc hẹp, ngừng né khi có thông tin an toàn |
| Khoảng 04:05 | Hai câu chat liên tiếp lặp lại lời người chơi | So từng dòng và cả cụm với lời người nói, thử sinh lại câu bị lặp |
| 05:30–05:40 | Còn một máy. Survivor đứng ở cửa phòng đã mở | Trận free nhưng máy bị loại vì Beast đứng gần, không có máy khả dụng, lối qua ngưỡng bị chặn |
| Khoảng 06:00 | Yêu cầu tìm PC gấp bị trả lời bằng câu hỏi ngược | Từ chỉ tốc độ ở cuối lệnh, câu phủ định, lời kể, đang dẫn người khác |

Cửa phòng trong đoạn 05:30 có lời nhắc đóng cửa và còn một máy. Ca cửa thoát mở mà nhân vật chưa về sảnh lấy từ mô tả riêng của người chơi. Video không ghi trạng thái nội bộ nên các lỗi tái hiện trong mô phỏng có thể chỉ giải thích một phần hiện tượng trong game.

## Thay đổi

- **Di chuyển chung**. Nếu hành lang chỉ còn một đoạn ngắn trước ngã rẽ, kiểm tra cả đường vào góc và lối tiếp theo. Bộ điều khiển không gửi hai lệnh đi tạm liên tiếp trong cùng nhịp khi chờ tính đường. Kiểm tra vai và nền khi giữ hướng. Bỏ chọn hướng ngẫu nhiên khi gỡ kẹt. Kết thúc bước gỡ kẹt khi đã đi qua đích hoặc khi lối đi thay đổi.
- **AutoHide và AutoHelp**. Dự báo khoảng cách gần nhất giữa hai người trong tối đa 0,67 giây theo vận tốc tương đối. Cân nhắc khoảng cách, chỗ rẽ, nền và hướng đang chạy. Thoát theo hướng còn trống sau lượt lách sát, bỏ vòng quay ngược bắt buộc. Thử thêm lối ngắn khi ba hướng đầu đều quá hẹp. Tách dữ liệu ngõ cụt theo tầng. Khi cần tìm đường ra khỏi góc, ưu tiên đoạn đầu đi được và tạm bỏ đích vừa kẹt trong hai giây. Kiểm tra nguy cơ cắt ngang ở cửa, khi vượt vật cản và lúc đi cứu. Khi có bằng chứng bị đánh hay bắt, hủy giả định an toàn.
- **Survivor**. Khi đã xác định free round, không loại máy chỉ vì Beast ở cạnh. Khi chưa có đích, nhường lối nếu đang chắn cửa thường và thấy nền trống an toàn. Giữ mã tiếp xúc bàn phím và thanh tiến độ. Bản ghi và AutoHop vẫn ở bản riêng.
- **Beast**. Có thể chuyển từ tuần tra sang đuổi ngay trong lượt phát hiện. Nếu điểm đón đầu bị chắn, kiểm tra hướng tới vị trí còn nhìn thấy. Khi mất dấu, giữ một điểm ngắn theo hướng đã quan sát nếu có nền, ngừng cập nhật vị trí khuất. Không dùng Runner khi đang dò dấu. Không ép nhảy để lấy lại nhịp.
- **Thoát cửa**. Duy trì lệnh đi khi cờ thoát bật sớm. Nếu đã vào vùng thoát nhưng mất tiến triển dọc lối đi hơn 1,05 giây, lùi ra ngoài vùng theo cùng làn rồi đi lại. Thời gian chờ tăng thêm 0,25 giây mỗi lần. Tối đa hai lần vào lại trong một lượt băng qua, sau đó đánh giá lại cửa. Kiểm tra sảnh mỗi nhịp và nhường quyền cho điều khiển tay, đổi vai hoặc bị bắt.
- **Chat**. Kiểm tra lặp lời, lời kể chưa có bằng chứng và chỉ đường bịa. Hỏi đang làm gì thì ưu tiên trạng thái đã xác nhận. Hiểu thêm các cách nhờ tìm PC gấp. Giữ lựa chọn cá nhân khi đổi model giữa chừng và tách khỏi câu hỏi về lựa chọn của người khác. Hội thoại tự do vẫn dùng Ollama. Không chỉnh trọng số Qwen, không thay quyền gửi hoặc bộ lọc của nền tảng.

## So sánh cùng đầu vào

| Mô phỏng | Live 5.1 | Live 5.2 |
|---|---:|---:|
| Cần rời vùng thoát rồi vào lại | 0/96 | 96/96 |
| Chỉ chậm về sảnh | 24/24 | 24/24 |
| Đoạn rẽ ngắn khi chờ đường | 32/64 | 64/64 |
| Beast cắt ngang | 5/24 | 24/24 |
| Hai góc hẹp, kể cả nhánh cụt | 48/48 | 48/48 |
| Đổi vị trí, tốc độ và nhịp cập nhật | 100/150 | 150/150 |
| Beast điều chỉnh hướng sau mỗi khoảng 0,17 giây | 40/40 | 40/40 |

Bài né chạy vòng `AH.Go` với hình học và vận tốc mô phỏng, tắt các đường đặc biệt qua cửa, nhảy cửa sổ và thả xuống tầng khác để đo riêng né trên nền. Mỗi lượt kéo dài 0,62 đến 1,6 giây. Điều kiện gồm di chuyển đủ xa, không kẹt, không đảo hướng đột ngột và giữ khoảng cách ít nhất 6,5 stud tại các mẫu. Ở nhóm cắt ngang, khoảng cách nhỏ nhất tăng từ 2,09 lên 8,59 stud. Nhóm đổi hướng đuổi tăng từ 10,93 lên 12,09 stud. Đây không phải tỉ lệ thắng hay bảo đảm không bị đánh.

Bài rẽ ngắn chạy `PlanStep`, `Move` và `GroundMoveStep` với bốn bộ điều khiển. Mô phỏng thêm 28 lượt qua thẳng cửa không đảo chiều và 12 lượt đi lại qua cửa dùng lệnh di chuyển theo từng khung hình. Phát lại 26 đoạn log PC đã giữ tiếp xúc tới cuối từng đoạn. Log có thể kết thúc trước khi hoàn tất máy. Chưa chạy trực tiếp trên bản đồ Roblox hoặc thiết bị MuMu của bạn. Chưa đo FPS thật hoặc chứng minh đường ngắn nhất cho mọi bản đồ.

Bộ kiểm tra có 115 bài Python. Trong gói ZIP đã giải nén, 42 bài Python chạy riêng cùng kiểm tra biên dịch Luau. Đã thử HTTP cục bộ với Qwen3 4B Instruct 2507 và phần nhận tin mô phỏng. Hai câu gửi thử chỉ xác minh đường truyền và phạm vi hội thoại. Chất lượng câu tự do vẫn thay đổi theo model, lịch sử và thời gian phản hồi.

## Chạy lại

Cần Luau CLI, Node và Python. Hai lệnh cuối cần Ollama cùng model đã cài.

```bash
git show d3879aa:v5 > /tmp/roc51.lua
python3 -B tests/regression52.py --baseline /tmp/roc51.lua
bash tests/run.sh
python3 -B tests/package.py
python3 -B tests/bridge.py --zip --real --receipt
python3 -B tests/bridge.py --zip --real
```
