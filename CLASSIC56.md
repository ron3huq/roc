# ROC Classic 5.6

Chỉ nạp **`v5.lua`** trong ZIP. Tệp này trùng với `v5` trên nhánh `classic56`. Bản gốc dùng để so sánh là `v5_classic` ở commit `8a834ac`. Gói mới chỉ có một bản chơi. Dịch vụ chat 5.5 vẫn tương thích qua giao thức 2. Tệp `live.py` là dịch vụ chat.

## Khi theo người chơi

Phím **8** và lệnh **`follow me`** dùng cùng bộ điều khiển. Khi đi xa, qua cửa hoặc lên tầng, nhân vật dùng đường đi của AutoFarm Classic. Trên đoạn ngắn thông thoáng, nhân vật giữ khoảng cách khoảng 6 studs, điều chỉnh bước theo tốc độ và hướng của người dẫn. Khi người dẫn rẽ ngang, bộ điều khiển ước tính khoảng cách sau 0,18 giây để tránh đứng lại ngay đầu khúc rẽ. Khi người dẫn dừng, nhân vật có thể dừng theo.

- Khi có thể qua góc, nhân vật kiểm tra cả lối vào lẫn lối ra. Đường hẹp có thể dùng bước ngắn hơn. Bộ điều khiển giữ tối đa 32 mốc để phát hiện lúc đi lặp vào ngõ cụt. Đổi tầng, đổi người, đổi đích xa hoặc bị ngắt thao tác sẽ xóa dữ liệu liên quan.
- AutoHide và AutoHelp bật cùng AutoFollow. Lượt theo cũ nhường điều khiển khi cần né hoặc cứu. Sau khi hết nguy hiểm, nhân vật đánh giá lại vị trí của người dẫn. Nếu vừa được cứu, người dẫn bị bắt, đang dùng máy hoặc đi qua cửa thoát, trạng thái hiện tại quyết định hành động tiếp theo.
- AutoHide tính khoảng cách gần nhất giữa hai hướng chạy trong tối đa 0,82 giây. Ở góc tường, cả đường Beast chạy tới góc và tầm nhìn sau góc đều phải thông. Khi nguy hiểm, AutoHide nhả thao tác hack của chính nó. Các kiểm tra giữ phím mở cửa vẫn được bảo toàn.
- Chat cầu cứu tự động chỉ dùng các biến thể `save` và `help`, có thể thêm tên, `me` và `pls`. Lệnh Beast như `get me` vẫn được nhận. Khi theo hoặc trò chuyện, nhân vật không tự xoay mặt hay phát emote. Ở sảnh có thể quay ngắn bằng một nhịp điều hướng, cách nhau ít nhất 6 giây. Emote thủ công và lệnh emote vẫn dùng được.

## Khi làm Beast

- Thấy người đủ điều kiện thì có thể đuổi ngay cả trong thời gian chờ tuần tra. Khi khuất tầm nhìn, Beast dùng điểm nhìn thấy gần nhất. Chế độ free round vẫn ưu tiên theo người đã yêu cầu.
- Kiểm tra độ cao vật cản, khoảng trống cho thân và đầu, chỗ đáp giữa và hai bên. Chỉ nhảy đơn nếu vượt được bậu cửa sổ, ngưỡng cửa hoặc rào thấp. Bỏ qua vent, tường kín, chỗ hụt sàn, lúc mang người và lúc dùng Runner.
- Ngưỡng bắt đầu vung búa tăng từ 3,25 lên 6,5 studs. Nhân vật vẫn tiến sát. Vùng trúng và kết quả do game quyết định.
- Khi hạ người và đến đủ gần, xác suất thử buộc dây ngay là 40%. Còn lại chờ 0,28–0,66 giây. Nhân vật kiểm tra lại người, khoảng cách, trạng thái và trận trước khi thao tác. Thử lại trong cùng lần hạ không bốc lại thời gian chờ. Chỉ dẫn đến pod khi đã xác nhận kết nối.

## Kiểm tra

Các số dưới đây đến từ Luau chạy với dịch vụ Roblox và chuyển động giả lập. Hai bản chạy cùng đầu vào. Mỗi hàng là một nhóm tình huống riêng.

| Tình huống | Classic 5.5 | Classic 5.6 |
|---|---:|---:|
| Rẽ góc hẹp trong lúc chờ tìm đường | 32/64 | 64/64 |
| Lùi ra khỏi chỗ bí rồi đổi hướng | 0/32 | 32/32 |
| Thoát tuyến đi qua lại khi bộ tìm đường trả chậm | 0/72 | 72/72 |
| Né đường cắt trong khoảng trống, nhóm ngắn | 5/24 | 24/24 |
| Né đường cắt trong khoảng trống, nhóm nhiều tốc độ | 0/50 | 50/50 |

- Trong 4.050 khung hình theo người trên mặt phẳng ở 15, 30, 60 và 120 FPS, lệnh chạy không bị ngắt. Bài này giả lập mặt sàn thông thoáng và đo đầu vào. Kết quả không đo FPS của thiết bị.
- Trong 8 bài bám đuổi 22 giây với đích di động, bộ tìm đường giữ nhịp qua mốc 7 giây khi cả hai nhân vật vẫn tiến lên. Trường hợp đích cố định vẫn kết thúc đúng hạn.
- Bộ rẽ chữ L của Beast qua 1.000 lượt. Bộ kiểm tra vật cản gồm 13 tình huống. Thử 1.000 giá trị đều nhau cho nhánh buộc dây cho ra 400 lượt ngay và 600 lượt trễ. Tỷ lệ trong một trận thực tế có thể khác.
- Nhóm đuổi bám mở rộng đạt **100/130**. 30 lượt còn lại có lúc khoảng cách xuống dưới 6,5 studs. Không ghi nhận dừng nhập hướng, va tường hoặc đảo chiều trong nhóm này. Chỉ số khoảng cách không cho biết game có ghi nhận cú đánh hay không.
- Phát lại 26 chuỗi tiến độ PC từ log cũ đều đạt. Đối chiếu mã xác nhận phần tương tác PC, giữ phím và xử lý ExitDoor giữ nguyên so với Classic 5.5.

Chạy `bash tests/run.sh` và `python3 -B tests/package.py` với Luau CLI, Python và Node trên PATH. Trong kho mã có kết quả chi tiết tại `tests/results/classic56.txt`, `tests/results/regression.txt` và `tests/results/package.txt`. Bài kiểm tra chat dùng dịch vụ mô phỏng phản hồi của model. Bản này thay đổi cách gọi cứu và điều khiển, không huấn luyện lại trọng số Qwen.

Chưa chạy trực tiếp trên Roblox hoặc MuMu. TikTok và YouTube trả HTTP 403 trong lần kiểm tra này. Nhịp quay ở sảnh và thời gian buộc dây dựa trên mô tả của bạn. Các bậu cửa hẹp, va chạm thật, độ trễ mạng và chuyển động avatar vẫn cần được đối chiếu trong môi trường chơi.
