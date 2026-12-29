# ROC · Ghi và xem lại di chuyển

## Bắt đầu

1. Giải nén ZIP. Chọn **một** tệp. `v5.lua` dùng để chơi như thường. `v5_record.lua` chứa toàn bộ v5 và phần ghi. Nếu đang chạy bản cũ, hãy dừng bản đó trước.
2. Để tự chuyển server, đặt tệp `v5recordautohop` từ GitHub hoặc `v5_record.lua` của gói này (bản v2) ở **thư mục gốc Workspace của Delta**. Chỉ dùng bản tin cậy của chính bạn. Chạy tệp này một lần. Đừng chạy kèm AutoHop cũ vì nó tự rời ván Beast.
3. Kiểm tra bảng ROC hiện **REC** và dung lượng tăng sau vài giây. Tệp nằm ở `Workspace/ROC_Logs/part_001.jsonl` và các số tiếp theo. Nếu báo ERR, hãy xem thông báo trên bảng. Thử **Mark** rồi **Split** và mở tệp trước khi treo lâu.
4. Kéo thanh tiêu đề bằng chuột hoặc cảm ứng. Dấu trừ thu nhỏ bảng. **Pause** dừng thu mẫu, đổi chế độ và yêu cầu chuyển server mới. Nó vẫn để chế độ chơi hiện hành chạy. **Start** ghi tiếp phần mới. **Mark** đánh dấu lỗi và yêu cầu lưu. **Split** chuyển phần. **2+2** và **Hop** bật khi chữ xanh. Tắt 2+2 nếu muốn tự chọn chế độ.
5. Phần chat dùng cách cài đặt trong README.md. Khi chơi Beast tự động, giữ AutoFarm và chat thường bật. Nếu đã bấm phím trong 45 giây đầu khiến chat chưa bật, dùng phím 5. Người chơi vẫn có thể tự điều khiển.

## Kiểm tra di chuyển bản 5.1

- Nếu gặp `need v5recordautohop`, đặt một bản đầy đủ của `v5_record.lua` ở thư mục gốc Workspace của Delta. Bản tải từ GitHub tên `v5recordautohop` cũng dùng được. Nếu máy còn nhiều bản, AutoHop sẽ đọc `v5recordautohop` trước. Để bản sao lưu ở thư mục riêng.
- Trong tệp có `build` bằng `5.1`, `nav.contact.at` là vị trí ô đang nhắm tới, `occupied` là các ô có đồng đội hoặc người đang tiến vào. So sánh `me.e`, `me.bar` và `nav.contact.confirmed` để biết phím E đã nhấn và thanh tiến độ đã chạy chưa. `round-corner` là lúc vòng mép bàn, `no-progress` là lần nhả E vì thanh không tăng.
- `loop-replan` ghi nhận bot quay lại vùng cũ trên cùng tầng và tính lại đường. `portal-out-of-reach` cho biết cửa đã mở nhưng bot vẫn ở xa. Các dòng này giúp tìm đoạn cần xem lại trong Replay.

## Lịch ván và AutoHop

- Lịch lặp gồm 2 ván AutoFarm và 2 ván AutoFollow. Bot giữ lựa chọn trong cả ván. Đổi map hoặc mất tín hiệu trận ít nhất 5 giây mới chốt ván. Ván Survivor phải có ít nhất 5 giây ở đúng chế độ mới tăng bộ đếm. Ván Beast, ngồi xem, hoặc không tìm được ai để theo đều được ghi riêng và không lấy lượt. Bảng hiện kế hoạch, còn trường mode trong frame là chế độ thực tế.
- AutoFollow chọn Survivor còn hoạt động, ưu tiên gần và cùng tầng. Khi người đó mất dấu tạm thời, bot chờ 3 giây. Nếu họ rời server, bot tìm người khác. Khi không có ứng viên, bot trở lại farm và tiếp tục tìm. Khi đang nhập tay, giữ phím tương tác, cứu, né, thực hiện lệnh hoặc qua cửa, lịch chờ để tránh giành điều khiển.
- **Giữ ván Beast.** Khi bạn còn trong trận, đang bị bắt, đang được cứu hoặc chưa xác định được vai, bot không tự rời ván. Khi ở sảnh nghỉ và chỉ còn tối đa 2 người liên tục 75 giây, bot tìm server công khai còn chỗ có từ 3 người.
- Nếu vào giữa ván hoặc đã bị loại và trở về sảnh, bot chờ xác nhận 12 giây có Survivor khác đang chơi. Nếu cửa đã được mở khóa hoặc đồng hồ còn tối đa 45 giây thì chờ ván tiếp. Danh sách server không cho biết tiến độ ván. Sau hai lần đổi liên tục vì vào giữa ván, bot ở lại chờ. Khi đã thoát, chỉ đổi nếu tất cả Survivor còn lại đứng yên ít nhất 60 giây và không có dấu hiệu bận tương tác, rồi xác nhận thêm 12 giây.
- Kiểm tra lại trước khi chuyển. Tệp checkpoint lưu tiến độ tiếp theo riêng cho server đích, tránh tính hai lần nếu chuyển thất bại. Thời gian chờ 150 giây sau khi chuyển áp dụng cho server ít người. Ghi ở sảnh khoảng 2–5 mẫu/giây. Replay và CSV tách đường đi ở Lobby khỏi map theo từng người.
- AutoHop cần đọc và ghi tệp, tra cứu server Roblox, TeleportService và `queue_on_teleport` hoặc `queueonteleport`. Tệp tự chạy sau khi chuyển lấy từ bản cục bộ ở bước 2. Thiếu tệp, thiếu hàm hàng đợi hoặc không ghi được thì hoãn chuyển. Delta có thể không thực thi hàng đợi dù đã nhận. Khi đó cần nạp lại tệp. Không bảo đảm kết nối, quyền truy cập hay khả năng treo qua đêm trên mọi máy.
- Các tệp `state0.json` và `state1.json` lưu luân phiên vị trí vòng ghi, tiến độ và mã server gần đây. Giữ chúng ở máy, không gửi cùng log. Tránh chạy hai phiên cùng ghi vào một thư mục.

## Cách gửi đoạn lỗi

Khi gặp lỗi, bấm **Mark** rồi chờ thêm 10–15 giây và bấm **Split**. Gửi các tệp `part_*.jsonl` chứa sự cố, tốt nhất gồm cả phần liền trước và sau. Cũng có thể nén các tệp JSONL sau một đêm. Chỉ cần thêm một câu về điều bạn đã thấy nếu nhớ. Không gửi tài khoản, token, chat, cả thư mục Delta hay state*.json. Mã P1, P2 thay đổi khi sang phiên mới. Bản ghi không có tên người chơi, UserId, nội dung chat hay dữ liệu phím thô. Chỉ thu thập và chia sẻ khi bạn được phép.

**Xem nhanh** bằng cách mở `Replay.html` trong trình duyệt và chọn hoặc kéo thả các tệp JSONL. Chọn từng tệp rồi chọn me, P1, P2… Nút Phát, tốc độ, thanh tua và danh sách sự kiện giúp đến sát thời điểm lỗi. Bỏ lọc tầng để xem đổi độ cao. Đường đi là vị trí quan sát được. Hướng nhìn và hướng chạy có thể khác nhau. Mặt bằng chỉ xấp xỉ theo khối và phần bản đồ máy đã tải.

**Tìm nhanh sau một đêm** bằng Python 3.9 trở lên trên máy tính. Sao chép các tệp JSONL vào thư mục ROC_Logs cạnh analyze.py rồi chạy lệnh sau từ thư mục chứa analyze.py.

```sh
python analyze.py ROC_Logs
```

- `review.csv` chỉ ra tệp, dòng, thời điểm trong Replay, tọa độ, lỗi tương tác, đứng kẹt và dấu hiệu đảo hướng. Đây là các đoạn nên xem lại. Đứng chờ hay né Beast cũng có thể bị đánh dấu.
- `movement.csv` thống kê từng người theo phần, vai và chế độ. Khoảng cách ngang tính bằng stud và vận tốc trung vị tính khi di chuyển. Bỏ các bước nhảy vị trí bất thường và khoảng trống dài.
- `zones.csv` chia bản đồ thành ô 12 stud theo X, Y, Z, so sánh trong cùng map và vai giữa bot với những người khác. Chỉ số ô bằng tọa độ chia 12 rồi làm tròn xuống. Chú ý so thời gian quan sát trước khi so số lần dừng hay nhảy.

## Cách đọc dữ liệu

JSONL dùng một đối tượng mỗi dòng. Header có schema, serial, session, map, round, step, thời điểm UTC và t tính bằng giây trên đồng hồ phiên. Sắp xếp theo session và serial. Trong mỗi phiên liên kết bằng t và mã người chơi. Không nối hai phiên chỉ vì cùng mã P1. Dòng cuối có thể dở nếu máy bị tắt.

| Loại | Nội dung |
|---|---|
| tracks | Mỗi hàng theo thứ tự id, role, x, y, z, vx, vy, vz, hướng nhìn x, y, z, trạng thái Humanoid, tốc độ ngang đo giữa hai mẫu, trên không 0/1, biến cố và khu vực lobby/map/unknown. Y là độ cao. Vận tốc là stud mỗi giây. |
| motion, gap, left | Bắt đầu, dừng, đổi hướng, quay ngược, rời đất, rơi, tiếp đất, mất dấu, đổi nhân vật hoặc bước nhảy vị trí. Phát hiện từ chuyển động, không suy ra phím của người khác. |
| frame, change | Vai, tình trạng game, vị trí, máy, tiến độ, hành động, điểm đến, vật cản, chủ điều khiển, mục tiêu theo, cứu, ExitDoor. Hunt có giai đoạn, khoảng cách, đích và thời gian Runner ước tính. |
| action | Mục tiêu Beast, chờ hoặc gửi Runner, thử đánh, gắn dây, chọn pod, yêu cầu tương tác và kết quả. Đối chiếu down, pod, e, bar để xác nhận kết quả trong game. |
| decision, stall | Tuyến dự tính, điểm nhảy, từ chối đi, thử lại, đứng kẹt. Khi kẹt có thể kèm tia kiểm tra khoảng trống ở ba độ cao theo tám hướng. |
| landmarks, geometry | PC và vị trí hack, pod, cửa thoát và cần gạt, vent, thang cuốn nhận diện được. Khối gần người chơi có vị trí, kích thước, trục, loại và vận tốc nếu có. ID khối chỉ có nghĩa trong phần hiện tại. |
| health, error | Số byte đã ghi, hàng chờ, mẫu rơi, lỗi, khoảng cách tối đa giữa các nhịp ghi và thời gian xử lý. Các số đo này không phải FPS. |
| phase, zone, lobbyPads | Phân biệt sảnh nghỉ, chờ giữa trận, bị loại, đã thoát, vào ván và vị trí ô bỏ phiếu. |
| start, end, controller, switch, hop, marker | Ranh giới ván, lý do chờ, thay đổi điều khiển, chuyển server và dấu tay. |

Khi trong trận, mục tiêu lấy mẫu vệt đường khoảng 5 lần mỗi giây, tăng lên khoảng 10 lần lúc đổi hướng nhanh, nhảy hay chạy nhanh. Nhịp thực phụ thuộc thiết bị. Vị trí người khác do Roblox đồng bộ nên có thể trễ, bị nội suy hoặc thiếu. Mỗi lần quét khối xét một vùng bán kính 19 stud, luân phiên qua người chơi. Dữ liệu giúp phân tích sau ván. Bot không tự học trọng số từ log.

Ghi theo lô khoảng 4 giây hoặc 32 KiB. Đổi phần sau tối đa 5 phút, gần 2 MiB, sang ván, sang sảnh hoặc bấm Split. Giữ 192 phần gần nhất, tối đa khoảng 384 MiB dữ liệu. **Khi đủ 192 phần, phần cũ nhất bị ghi đè**. Nếu thiếu appendfile, giới hạn giảm còn 512 KiB mỗi phần. Số giờ lưu được thay đổi theo số người, thời lượng trận và lượng sự kiện. Hàng chờ giới hạn 128 KiB. Lỗi lưu kéo dài có thể mất mẫu. Xem lost và err trên bảng. Sao chép phần cần giữ trước khi ghi tiếp lâu.
