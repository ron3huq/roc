# ROC Live 5.3

Bản thử cho NPC và môi trường mô phỏng được phép. Gói `ROC_AI_60s.zip` chứa `v5.lua`, dịch vụ chat và hướng dẫn. Dùng Ctrl+C để tắt dịch vụ cũ. Giải nén vào thư mục riêng, giữ cấu hình MuMu và `platform-tools`, chạy `Start_AI.bat` rồi đợi `ROC live 5.3` và `Ready`. Với MuMu, đợi thêm `port ready`. Nạp `v5.lua` một lần. Muốn quay lại thì thay cả hai thành phần bằng [gói Live 5.2](https://raw.githubusercontent.com/ron3huq/roc/b675bcef5199742cf71a49a3ffb2a06c4330df8a/ROC_AI_60s.zip).

## Worship và Head

- **Moves, bảng 12, ô 4**. Bấm Worship một lần để chạy Worship 2 (`56146409`) rồi Worship (`56153856`). Nút hiển thị 1/2 và 2/2 theo tiến trình. Bấm tắt giữa chừng sẽ hủy cả chuỗi. Bật lại bắt đầu từ phần đầu.
- Bản cũ đã có hai mã nhưng phụ thuộc tín hiệu dừng của đoạn đầu. Bản này chờ cả hai đoạn sẵn sàng, tắt lặp, kiểm tra đồng hồ phát và xử lý cả trường hợp mất tín hiệu hoặc đoạn đầu tự lặp. Tín hiệu đến trễ của lượt trước không được khởi động lại đoạn sau. Nếu sau 8 giây tài nguyên vẫn thiếu, nút trở về trạng thái tắt.
- **Bảng 1 và 4** giữ nguyên. Các Head còn lại nằm cạnh nhau ở **5–8** theo thứ tự Head Replies, Head Poses, Head Talk, Head Style. Head Scratch ở cuối bảng 8. Effects đứng trước Music rồi tới MainEmote. Mỗi bảng vẫn có 5 ô.
- Với 20 động tác Head dùng tư thế tay tĩnh, đặt tay trước khi chạy đầu, khôi phục lớp tay khi lớp này rơi hoặc lệch và ổn định khớp vai R6 cục bộ trước bước vật lý. Tránh ghi đè vai khi cầm dụng cụ, bị ngã hoặc phối hợp với emote thân khác. Robot 1 và Robot 2 giữ chuyển động toàn thân như nguồn V17. Head Scratch có động tác tay riêng.
- Mô phỏng 20 trường hợp chuyển đoạn ở 4 tốc độ, kiểm tra hủy giữa chừng, tín hiệu trễ, 20 tư thế tay và trường hợp cầm dụng cụ. Chưa xác nhận hình ảnh ở máy khác, độ trễ tải từng tài nguyên hoặc khả năng đồng bộ tư thế vai qua mạng.

## Đối chiếu video

Đã kiểm tra tệp 13 phút 39 giây từ [release người dùng cung cấp](https://github.com/ron3huq/roc/releases/tag/backup-before-roc-logs-f2e262c), lấy mẫu 5 hình/giây và xem kỹ các đoạn đáng chú ý. Mốc dưới đây là thời gian trong video. Hình ảnh không cho biết chính xác lệnh nội bộ của từng nhân vật. Các bài thử dựng lại tình huống bằng hình học đơn giản.

| Mốc gần đúng | Quan sát | Cách xử lý đã thử |
|---|---|---|
| 04:55–05:27 | Beast quay lại khu vực cầu thang và cửa đỏ | Giảm ưu tiên điểm vừa kiểm tra, chọn lối khác khi không tiến được |
| 06:38–06:50 | Survivor xoay ở bàn và khung cửa khi Beast áp sát | Tính điểm cắt đường và khoảng cách trong bước tiếp theo |
| 09:54–10:10 | Cửa sổ trên trái, kẹt cạnh bụi cây sát thân cây và tường | Kiểm tra lối lùi và mặt đất ở cả hai bên trước khi bước xuống |
| 11:11–11:51 | Cửa sổ trên phải gần như đứng yên ở hàng cây | Đo quãng đường nhân vật thực sự đi được qua nhiều lần đổi đích |
| Khoảng 13:26 | Cử động tay khi đổi tư thế ở sảnh | Kiểm tra riêng từng lớp tay trong bộ Head, không suy đoán mã emote từ ảnh |

## Di chuyển

- **Rẽ và chờ đường**. Cho phép chuyển sớm sang đúng một đoạn kế tiếp trong tối đa 0,15 giây, kiểm tra lại từ vị trí thật. Khi bộ tìm đường chưa trả kết quả, giữ đà nếu phía trước còn nền và đủ chỗ hoặc thử lệch 30 độ. Hủy khi đổi quyền điều khiển, gặp vent, đổi tầng, cần nhảy hay đang tương tác.
- **Thoát kẹt**. Dùng lịch sử 8 vị trí để tìm đường vào trước đó. Khi đang chạy mà gần như đứng yên khoảng 0,29 giây, hoặc 0,18 giây lúc nguy hiểm, thử đi ngang hay lùi. Nếu lối vừa chọn bị chặn, xét lối khác ngay. Hạn chế thử lại hướng không có tiến triển. Chỉ bước xuống bậc thấp khi kiểm tra được khoảng trống thân người và nền đỡ ở giữa lẫn hai mép. Không tự nhảy qua hố hay vent.
- **Beast**. Lưu tối đa 24 khu vực vừa qua, giảm dần ảnh hưởng trong 20 giây. Bỏ điểm cửa không có tiến triển, xét lại mục tiêu khi đuổi bế tắc và thử lối gần còn trống khi hết điểm tuần tra khả dụng. Không tăng tốc độ nhân vật.
- **AutoHide**. Đối chiếu bản đầu tiên tạo tệp `v5` tại [83987dc](https://github.com/ron3huq/roc/blob/83987dc/v5). Dùng lại điều kiện áp sát và hai góc né 45/60 độ. Bổ sung so sánh khoảng cách dự kiến, đường chéo nhẹ khi còn lối dài, lối rẽ vuông góc ở ngã ba và kiểm tra đường cụt. Giữ hướng đang an toàn, xét lại sớm khi Beast sắp cắt ngang. Giữ cơ chế tương tác PC và vào lại cửa thoát của Live 5.2.

## So sánh cùng đầu vào

| Bài thử Luau | Live 5.2 | Live 5.3 |
|---|---:|---:|
| Thoát hốc khi bộ tìm đường vẫn báo hướng cũ trống | 0/32 | 32/32 |
| Rẽ đúng ngay khung hình chuyển đoạn khi bộ tìm đường cập nhật muộn | 0/32 | 32/32 |
| Rẽ sớm sai trong 320 tình huống cần chặn | 0 | 0 |
| Né trên nền ở bộ kiểm tra cũ | 262/262 | 262/262 |
| Đuổi 3,5 giây | 30/40 | 40/40 |
| Đuổi 2 giây | 20/30 | 20/30 |
| Đuổi 1,8 giây | 20/30 | 20/30 |
| Đuổi 1,5 giây | 20/30 | 20/30 |
| Tổng 4 nhóm đuổi bổ sung | 90/130 | 100/130 |

Thời gian chậm nhất đến bước đầu tiên thoát hốc là 0,48 giây trong mô phỏng. Hai bài đầu cố tình tạo lỗi chờ đường và dữ liệu cũ. Điểm 0 của bản trước chỉ áp dụng cho điều kiện hẹp đó. Bài rẽ, thoát hốc dùng 4 bộ điều khiển, 4 nhịp cập nhật và 2 bên. Có thêm 7 bài kiểm tra mặt sàn và 6 bài tuần tra.

Bài né đo chuyển động trên nền, không dùng nhảy, cửa đặc biệt hay đổi tầng. Điều kiện đạt gồm tiến đủ xa, giữ khoảng cách ít nhất 6,5 stud ở các mẫu, không đứng, đâm vật cản hay đảo hướng gắt. Còn 30/130 lượt không đạt khoảng cách. Hai nhóm 1,8 và 1,5 giây có khoảng cách xấu nhất giảm lần lượt từ 5,29 xuống 5,02 và 4,77 xuống 4,59 stud. Kết quả chỉ đo các tình huống đã dựng. Chưa đo tỉ lệ thắng, FPS thật hay đường ngắn nhất từng bản đồ trong Roblox và MuMu.

Đã phát lại 26 đoạn log tương tác máy tính. Cả 26 giữ được tiếp xúc đến cuối đoạn ghi, có đoạn kết thúc trước khi máy hoàn tất. Bài cửa thoát đạt 96/96 lượt cần vào lại và 24/24 lượt chỉ chậm chuyển sảnh. Không đóng gói log riêng, video, Recorder hay AutoHop.

## Chat

Huấn luyện lại bộ phân loại 8 kiểu lượt thoại trên 3.176 mẫu tổng hợp, 33 vòng. Với ngưỡng tin cậy dùng khi chạy, kết quả trên 50 câu kiểm tra nội bộ tăng từ 45 lên 48. Bộ cũ giảm từ 26/26 còn 25/26, bộ bổ sung tăng từ 19/24 lên 23/24. Hai câu bị xếp trung tính là “you're changing your mind again” và “is the wall winning”. Đây là bộ đã xem khi phát triển, chưa đo độ tự nhiên chung của hội thoại.

Tách câu hỏi về lựa chọn của người chơi khỏi câu hỏi về lựa chọn của chính nhân vật. Dùng câu trước đã xác nhận gửi, tránh kể vị trí thiếu dữ kiện và hạn chế chen chuyện game vào câu trả lời về anime, âm nhạc hoặc đồ uống. Dịch vụ vẫn dùng Ollama để sinh hội thoại tự do. Trọng số Qwen giữ nguyên. Độ trễ và chất lượng thay đổi theo model và máy.

## Kiểm tra lại

Cần Luau CLI, Node và Python. Huấn luyện lại cần scikit-learn. Các bài HTTP thực cần Ollama và model tương ứng. Phần nhận tin và điều khiển nhân vật được mô phỏng.

```bash
git show b675bce:v5 > /tmp/live52.lua
python3 -B tests/regression53.py --baseline /tmp/live52.lua
bash tests/run.sh
OPENBLAS_NUM_THREADS=1 python3 -B local_chat/train_turns.py
python3 -B tests/package.py
python3 -B tests/bridge.py --zip --real --receipt
python3 -B tests/bridge.py --zip --real
ROC_MODEL=qwen2.5:3b python3 -B tests/bridge.py --zip --real
```

Xem kết quả trong `tests/results/`, gồm `compare-53.txt`, `regression.txt`, `train_turns.txt`, `package.txt` và `bridge.txt`.
