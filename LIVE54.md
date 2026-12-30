# ROC Live 5.4

Nếu đang dùng Live 5.3, chỉ cần thay `v5.lua` và nạp một lần. Không cần huấn luyện hoặc cài lại AI. Mã hội thoại và giao thức 2 giữ nguyên, chỉ đổi số phiên bản dịch vụ trong gói mới. Có thể quay lại [Live 5.3](https://raw.githubusercontent.com/ron3huq/roc/65bb53bad269355061152b5a3efdf5a2bf9e44b4/ROC_AI_60s.zip). Không thay thuật toán đi đường, PC hay cửa thoát.

## Tay giật khi bật Head

Video 8,53 giây có 256 khung hình. Ở các mốc khoảng 0,5 giây, 2,5 giây và 4,5 giây, việc bật các nút Head Nod, Nope và Shake L đi kèm thay đổi góc tay cầm búa. Khi tắt emote, tay lại trở về tư thế cũ. Người dùng cũng gặp tình trạng này ở sảnh và khi làm Survivor.

Live 5.3 phát hoạt ảnh toàn thân trên nhân vật rồi dùng thêm các lớp tư thế để che chuyển động tay. Các lớp này có thể thay đổi tư thế đang cầm búa ngay cả khi giữ đúng một khung hình. Bản mới phát nguồn trên mô hình R6 vô hình chỉ có gốc, thân và đầu. Mô hình không va chạm, không nhận chạm và không tham gia truy vấn vật lý. Mỗi lần cập nhật, chỉ góc xoay ở khớp cổ được áp dụng cho nhân vật. Tay, búa và hoạt ảnh đi bộ tiếp tục do game điều khiển.

- Áp dụng cho 22 emote Head từ V17 và Tilt Head, kể cả nghiêng đầu tự động. Không phân biệt vai. Hai Head Robot cũng chỉ lấy phần cổ. Head Scratch là động tác gãi đầu bằng tay riêng nên vẫn giữ chuyển động tay.
- Bảng 1 và 4 giữ nguyên. Các Head còn lại vẫn ở bảng 5–8. Multi phối các góc xoay ở cổ. Tắt emote, chết hoặc gỡ script sẽ dọn mô hình phụ.
- **Giới hạn**. Thay đổi khớp cổ diễn ra trên máy đang chạy script. Người chơi khác có thể không thấy. Các clip phụ thuộc cả chuyển động thân có thể trông nhẹ hơn trước. Cần nhân vật R6, các khớp gốc còn nguyên và quyền tải hoạt ảnh.

## Worship

Bảng **Moves**, ô **4**, bấm một lần. Phần 1/2 chạy CannonUp (`56146409`, Worship 2 cũ). Phần 2/2 chạy CannonDown (`56153856`, Worship cũ). Bấm tắt sẽ hủy cả chuỗi. Lần tiếp theo bắt đầu lại từ phần 1.

Hai tài nguyên phải sẵn sàng trước khi bắt đầu. Một đồng hồ điều khiển cả hai phần, có giữ ngắn ở đỉnh rồi bật phần sau trước khi nhả phần đầu. Nếu track tự dừng, tự lặp hoặc lệch nhịp, bộ phát đưa nó về thời điểm đang cần. Dấu `...` là đang tải. `!1` hoặc `!2` cho biết phần tương ứng không tải được hoặc không có độ dài hợp lệ sau 8 giây. Clip mới chỉ có Head, không có cảnh Worship nên chưa xác minh tư thế tay của chính hai tài nguyên trên thiết bị.

## Silent Help

**H** và nút **Silent Help [H]** có cùng tác dụng. Đây là thao tác một lần. Nút **AutoHelp** riêng vẫn điều khiển chế độ tự đi cứu như trước. Nếu chỉ muốn tự điều khiển, để chế độ tự đi cứu tắt.

- Khi máy chủ có khả năng cứu từ xa được cấp phép, H gửi một yêu cầu và chờ phản hồi tối đa 4 giây. Máy chủ chọn đồng đội và xác nhận kết quả.
- Trên máy chủ thông thường, H ưu tiên đồng đội mà game cho bạn tương tác. Nếu chưa có thao tác cứu, nút chờ tối đa 10 giây trong khi bạn tiếp tục chạy. Bấm H lần nữa để hủy chờ. Khi game cho phép tương tác đúng pod, giữ thao tác tối đa 2 giây. Không tự đi tới pod, dịch chuyển, chiếm phím di chuyển hoặc gửi tin chat.
- H không giành lượt đang dùng PC, mở cửa hoặc giữ E. Đổi vai, đổi nhân vật, thay người trong pod hay gỡ script sẽ hủy yêu cầu liên quan. **Chỉ thay script phía người chơi không thể bật quyền cứu từ xa trên máy chủ khác.**

| Nút | Ý nghĩa |
|---|---|
| WAIT | Đã nhận lần bấm, chờ thao tác cứu khả dụng |
| ... | Đang thực hiện hoặc đợi máy chủ |
| FREE | Đồng đội đã tự do, kể cả khi người khác vừa cứu |
| OK | Máy chủ xác nhận yêu cầu cứu thành công |
| NO POD | Không tìm thấy đồng đội phù hợp |
| NO ACTION | Chưa được tương tác trong thời gian chờ hoặc đang bận |
| STOP | Tình huống hoặc mục tiêu đã đổi |
| UNAVAILABLE, DENIED | Chưa đủ điều kiện hoặc máy chủ từ chối |
| TIMEOUT, ERROR | Hết thời gian chờ hoặc xảy ra lỗi |

### Dành cho chủ trải nghiệm

`server/SilentHelp.luau` là ModuleScript tùy chọn, không chạy ở máy người chơi. Chỉ dùng với trải nghiệm bạn quản lý. Trong ServerScriptService, gọi hàm do module trả về với các hàm xử lý của chính game. Các hàm này phải chạy đồng bộ và dùng dữ liệu phía máy chủ.

| Hàm | Hợp đồng |
|---|---|
| `round(player)` | Định danh của trận đang diễn ra hoặc nil ngoài trận |
| `survivor(player)` | Đúng khi người chơi là Survivor của trận, kể cả khi bị nhốt |
| `capture(player)` | Định danh duy nhất cho lần bị nhốt hiện tại, hoặc nil |
| `allow(helper, target, capture, round)` | Kiểm tra quyền dùng kỹ năng, đội, thời gian hồi và luật của game |
| `release(helper, target, capture, round)` | Kiểm tra lại và giải cứu bằng hệ thống chính thức của game. Trả true sau khi đã cập nhật trạng thái |

Máy chủ tự chọn đồng đội hợp lệ gần nhất. Máy khách chỉ gửi số thứ tự yêu cầu. Module kiểm tra người chơi còn sống, cùng trận, đúng lần bị nhốt, giới hạn nhịp yêu cầu và xác nhận đã rời trạng thái bị nhốt trước khi báo thành công. Hàm cài đặt trả về hàm dọn kết nối. Module không sửa luật của game khác và cần được nối với hệ thống cứu của trải nghiệm trước khi dùng.

## Kiểm thử

- 96 lượt chuyển Worship ở 4 tốc độ và 4 nhịp cập nhật, với 6 trường hợp gồm bình thường, tự lặp, mất phát, đứng thời gian, mất trọng số và đoạn hai rất ngắn. Kiểm tra thêm tài nguyên thiếu, hủy khi đang chạy và bật lại.
- 69 lượt cho 22 Head và Tilt Head qua ba vai. Dùng bộ nhận phím, vòng dựng hình, PreAnimation và PreSimulation của script với mô hình giả. Kiểm tra không phát lên Animator thân thật và không sửa vai. Có kiểm tra Multi và dọn mô hình.
- 22 tình huống H phía máy khách. Kiểm tra phía máy chủ với hai đồng đội, đổi trận, đổi người bị nhốt, yêu cầu trùng và yêu cầu không đủ quyền.
- Luau mô phỏng đồng hồ, trạng thái khớp, máy chủ và các sự kiện. Chưa chạy Roblox hoặc MuMu thật. Các bài thử không đo chất lượng hình ảnh, độ trễ thực, đồng bộ sang máy khác hoặc quyền tải tài nguyên của game.

Chạy lại từ thư mục gốc với Luau CLI, Python và Node.

```bash
python3 -B tests/regression54.py
bash tests/run.sh
python3 -B tests/package.py
sha256sum -c tests/results/artifacts.sha256
```
