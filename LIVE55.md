# ROC Live 5.5 · Hai bản di chuyển

Chỉ nạp **một** bản trong mỗi phiên. Để so sánh, tắt phiên cũ rồi mở lại trên cùng bản đồ và cùng vai trò. Cả hai dùng giao thức chat 2. Nếu đã chạy dịch vụ Live 5.4 thì chỉ cần thay tệp Luau. ZIP có hướng dẫn khởi động dịch vụ trong `README.md`.

| Bản | Trong kho | Trong ZIP | Nên thử khi |
|---|---|---|---|
| **1 · Classic** | [v5_classic](v5_classic) | `v5_classic.lua` | Muốn giữ cách di chuyển và AutoHide của `v5.txt` |
| **2 · Live** | [v5](v5) | `v5.lua` | Muốn thử xử lý vòng lặp, ngưỡng cửa và chuyển phòng theo video mới |

Có thể quay lại [Live 5.4](https://raw.githubusercontent.com/ron3huq/roc/dfbe991b43bf419327f49e6ea8b066cb1fc681e2/v5). Hai bản cùng giữ giao diện, emote, phím H, AI và chế độ free round. Không kèm Recorder hoặc AutoHop. Nội dung hội thoại và trọng số AI giữ như 5.4.

## Bản 1

- Dùng bộ tìm đường, bước đi, cách chọn máy, AutoFollow, AutoHide, đường cứu đồng đội và di chuyển sảnh từ `v5.txt`. Tệp đính kèm có SHA-256 `460ea60ab45f0066e61b029e003145b0e8a016e47bfa09b1d5f7c7d2c4ed9dea`. Phần theo dõi phiên, quyền điều khiển, giao diện và chat dùng Live.
- Vẫn chọn và đi tới vị trí trigger theo bản cũ. Khi tiếp cận, kiểm tra lại chỗ trống, nhận đúng bàn phím, giữ tương tác và xác nhận tiến độ bằng bộ điều khiển mới. Dùng chung toàn bộ phần tương tác cửa thoát, kể cả khi đồng đội về sảnh trước.
- Khi ghép mã, đã sửa hai chỗ tính bán kính dừng động và vòng thử lại đường thẳng bị chặn có thể chạy mãi trong cùng một khung hình. Nếu cách tìm lối cũ chưa trả hướng đi, thử bước ngang có kiểm tra nền và va chạm rồi nhường khung hình cho bộ tìm đường. Đây là các điều chỉnh có chủ đích bên trong `WalkTo`.
- Dùng vòng đuổi và chọn người từ [605b182](https://github.com/ron3huq/roc/commit/605b182be9d683f5f77101f4529d3c0152d6b66b). Khi tự săn, Beast ưu tiên người nhìn thấy, đón hướng chạy trên đoạn trống và quay về bộ tìm đường cũ ở góc khuất. Khi mất dấu, tìm tới điểm quan sát cuối trong tối đa 2,6 giây. Có thể chuyển sang người khác khi đuổi không tiến triển. Giữ riêng lệnh chỉ định mục tiêu, thao tác Runner và xác nhận dây, pod từ Live. Chặn nhảy định kỳ khi làm Beast, tránh nhảy lúc dùng Runner hay đang kéo người.
- Khi không thấy ai, kiểm tra máy chưa xong, phía trong cửa thoát hoặc cửa phòng. Nếu mất quyền điều khiển trong lúc chuyển mục tiêu thì bỏ quyết định cũ.

## Bản 2 và video 041505

Đã ghép 21 phần RAR, kiểm tra CRC và lấy mẫu 4 hình mỗi giây trong video dài 603,53 giây. Thời gian tính từ đầu video. Hình ảnh cho phép nhận ra các đoạn quay lại và bị truy đuổi. Video không có nhật ký quyết định nội bộ để xác nhận nguyên nhân của từng bước.

| Mốc gần đúng | Quan sát | Điều chỉnh trong bản 2 |
|---|---|---|
| 01:31–01:49 | Survivor quay lại khu vực cửa và pod vừa rời | Loại tuyến đi xuyên cửa rồi lập tức đi ngược qua chính cửa đó. Hạn chế chọn lại cửa vừa thử khi vẫn đang tìm lối ra cho cùng một đích |
| 04:40–05:48 | Beast nhiều lần đi qua phòng có máy xanh, hành lang, cửa và tủ | Giữ đích là máy cần kiểm tra. Ghi nhận cả máy thấy rõ dọc đường. Ưu tiên phòng chưa kiểm tra, tạm hoãn điểm thất bại và xét lại khi có người xuất hiện |
| 07:48–08:06 | Survivor đổi hướng liên tục cạnh kệ, tường và ô thông gió | Ghi tối đa 32 mẫu theo quãng đường. Khi lặp lại cùng đoạn theo cùng chiều, chặn tạm chiều đó và thử lối ngang. Vẫn cho phép lùi ra khỏi ngõ cụt |
| 09:19–09:31 | Survivor qua các lối hẹp khi Beast đuổi sát | Tính điểm gặp nếu hai hướng chạy cắt nhau. Kiểm tra lối ra sau cửa, tránh kéo nhân vật lùi về ngưỡng vừa qua |

## Kết quả kiểm tra cục bộ

| Bài dựng riêng cho bản 2 | Live 5.4 | Live 5.5 bản 2 |
|---|---:|---:|
| Chọn được lối bên khi đi vào cùng đoạn kẹt lần thứ hai | 0/96 | 96/96 |
| Đến đích trong 5 giây với hướng tạm bị lặp khi chờ tính đường | 0/72 | 72/72 |
| Bỏ tuyến quay lại qua cùng cửa | 0/2 | 2/2 |
| Tránh quay về ngưỡng đã chạy qua | 0/4 | 4/4 |
| Chọn máy chưa được kiểm tra thay vì quay lại phòng cũ | 0/5 | 5/5 |

Các bài trên cố ý tạo lỗi của bản 5.4. Chúng không đo tỉ lệ thành công chung. Bài 72 lượt chạy hàm `WalkTo` thật với mô hình mặt bằng, chuyển động và bộ lập đường tạm giả lập. Thời gian lâu nhất 3,72 giây, không ghi nhận nhịp đứng hoặc đâm tường trong 72 lượt. Bản 1 giữ cách đi cũ và không áp dụng bộ tránh lặp của bản 2.

- Cả hai bản đạt 96/96 lượt di chuyển ở bộ thử đường cơ bản, 96/96 lượt phải vào lại cửa và 24/24 lượt chờ về sảnh. Mỗi bản giữ tương tác tới cuối 26/26 đoạn log PC. Có đoạn log kết thúc khi máy còn đang hack.
- Cả hai qua 6 tình huống chuyển giữa tuần tra, đuổi người, cửa thoát và hủy tác vụ. Bản 1 có thêm kiểm tra đường đi AutoFollow riêng. Các bài thử máy, cửa, xác nhận pod và chế độ free round chạy trên từng tệp.
- Bài né nâng cao của bản 2 vẫn đạt **100/130** lượt giữ được khoảng cách tối thiểu 6,5 stud cùng các điều kiện di chuyển. 30 lượt không giữ đủ khoảng cách. Không có bằng chứng rằng bản này né được mọi pha truy đuổi.
- Chưa chạy trực tiếp trên Roblox hay MuMu. Cần kiểm tra thực tế độ trễ tải bản đồ, va chạm, tốc độ khung hình và xử lý của máy chủ. Chưa có cơ sở khẳng định bản nào thắng nhiều hơn.

Chạy `bash tests/run.sh` với Luau CLI trên PATH. Để so lại với bản trước, trích `v5` từ commit `dfbe991` và chạy `python3 -B tests/regression55.py --baseline /đường/dẫn/v5_cũ`. Xem `tests/results/live55.txt`, `tests/results/regression.txt` và `tests/results/package.txt`. Không đưa video, log người chơi hoặc tệp gốc riêng vào kho.
