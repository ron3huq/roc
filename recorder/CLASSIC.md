# Các bản ghi Classic

Mỗi phiên chỉ nạp **một** script. Mỗi tệp có đủ client, Head V17, Tilt Head và hai nút Worship độc lập ở Moves. Muốn so sánh cùng một đường đi, thử cùng vai, cùng bản đồ và cùng thao tác.

| Script | Di chuyển | Thư mục bên trong Workspace của Delta |
| --- | --- | --- |
| classic56_record.lua | Classic 94076b1 giữ nguyên điều khiển di chuyển | ROC_Classic56_auto hoặc ROC_Classic56_manual |
| classic57_record.lua | Classic 5.7 có thay đổi theo người và săn đuổi | ROC_Classic57_auto hoặc ROC_Classic57_manual |
| classic58_record.lua | Classic 5.8 tách điều khiển Beast khỏi chat, cập nhật di chuyển và cửa thoát | ROC_Classic58_auto hoặc ROC_Classic58_manual |

**REC** xuất hiện khi ghi tự động. Kiểm tra số KB tăng và mục errors trên bảng. Dùng thanh tiêu đề để kéo, bấm dấu trừ để thu nhỏ. Script lưu cục bộ, không tự gửi nhật ký và không tự đổi server.

- **Manual** bắt đầu phần ghi riêng. Tắt AutoFarm, AutoFollow, AutoHide, AutoHelp và AI để bạn tự chơi cả hai vai. Nếu tự bật lại các tính năng, bản ghi vẫn đánh dấu trạng thái thực của bộ điều khiển. Có thể dùng lại **Auto** để bật AutoFarm, AutoHide, AutoHelp và khôi phục AI nếu trước đó đang bật. Dùng phím 8 để chọn lại người theo.
- **Mark** đánh dấu tình huống và yêu cầu ghi bộ đệm ra đĩa. **Split** kết thúc phần hiện tại và mở phần kế tiếp. **Pause** ngừng lấy mẫu và lưu phần đang ghi. **Start** tiếp tục trong phần mới. Đợi thấy tên phần đổi trước khi tắt ứng dụng. Nếu hiện ERR, kiểm tra quyền đọc ghi, dung lượng trống và bấm lại nút sau khi khắc phục.
- Mỗi thư mục giữ tối đa 96 phần. Mỗi phần tối đa 5 phút hoặc 2 MiB. Nếu môi trường chỉ ghi đè, giới hạn là 512 KiB mỗi phần. Tệp cũ nhất được dùng lại khi vòng đầy. Ghi bộ đệm mỗi 4 giây hoặc 32 KiB. Bộ đệm tối đa 128 KiB. Đóng ứng dụng đột ngột có thể mất phần chưa lưu. Lưu riêng tệp quan trọng trước khi chạy dài.
- Lúc gặp lỗi bấm Mark, đi tiếp vài giây rồi bấm Split. Giữ phần có dấu và phần ngay trước đó. Có thể nén cả thư mục rồi gửi lại. Mở Replay.html và chọn các tệp part_*.jsonl trong một thư mục để xem lại. Dùng Python với lệnh `python analyze.py "đường dẫn thư mục"` để xuất bảng.

## Dữ liệu

Mỗi dòng JSONL có thời gian tính bằng giây. Header ghi phiên bản, phiên chơi và chế độ. Các mẫu gồm vị trí, tốc độ, hướng nhìn, hướng đi, nhảy, ngã, dừng, đổi hướng, vật cản, cửa, máy, pod, vùng sảnh, trạng thái vai, mục tiêu và quyết định tìm đường. Có thêm góc camera, đầu vào di chuyển và tương tác của máy mình khi trò chơi cho phép đọc. Không lấy nội dung chat. Mã P1, P2 chỉ dùng trong phiên. Chuyển động người khác dựa vào trạng thái game đã đồng bộ, không biết phím họ bấm.

Các tệp chỉ mô tả hình học đã quan sát quanh người chơi. Chúng không chứa toàn bộ bản đồ hay video. Các mẫu có thể bị thưa khi máy chậm. Xem lost, errors và các dòng health trước khi kết luận nhân vật thật sự đứng yên. Dữ liệu của Manual được tách để đối chiếu với cách đi tự động, không tự huấn luyện lại mô hình.

Trong trận, cadence lấy mẫu khoảng 30 lần mỗi giây khi tốc độ khung hình cho phép. Khi hướng di chuyển về 0, bắt đầu lại hoặc đảo mạnh, bộ ghi giữ thêm mẫu ở khung đó. Mỗi hàng lưu thời gian, khoảng cách giữa hai khung tính bằng ms, hướng đi XZ, vận tốc XYZ, hướng mặt XZ, hướng tới đích XZ, cờ trên không và cờ đổi hướng.

Trong review.csv, brief input gap đánh dấu lần mất hướng di chuyển dưới 220 ms rồi có lại. input reversed đánh dấu đổi hướng đột ngột. Đối chiếu thời điểm trong detail với vận tốc và trạng thái lúc đó vì người chơi có thể chủ động dừng hoặc quay đầu. movement.csv tổng hợp theo người và vai. zones.csv gom theo khu vực trên bản đồ.

Ở bản 5.8, xem thêm trường nav.beastControl trong dòng frame để biết trạng thái chat, AutoFarm, điều khiển tay, vai trong trận và tác vụ Beast. Trường hunt.phase chỉ mô tả giai đoạn chung. Khi nhân vật đứng yên, hãy xem thêm nav.owner và nav.motionActive.
