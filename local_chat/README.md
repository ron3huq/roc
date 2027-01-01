# ROC Classic 5.8

Bản thử nghiệm cho NPC và mô phỏng được phép. Classic là bản duy nhất trong gói. Nạp `v5.lua` trong ZIP hoặc `v5` trên nhánh `classic58`. Cả hai có cùng nội dung. Gói gồm dịch vụ hội thoại cục bộ và bộ kiểm tra. Recorder, AutoHop, Ollama, Qwen và ADB không nằm trong gói. Xem `REPORT.md` trong ZIP hoặc `CLASSIC58.md` trong mã nguồn.

## Cập nhật trên Windows

1. Đóng cửa sổ AI cũ bằng Ctrl+C. Giải nén cả ZIP. Giữ thư mục `platform-tools` và tệp `mumu_port.txt` nếu đã có. Bản mới dùng `live.py`, chạy từ `Start_AI.bat`.
2. Cần [Python](https://www.python.org/downloads/windows/) 3.9 trở lên và [Ollama](https://ollama.com/download/windows). Nếu chưa có model, mở CMD và chạy `ollama pull qwen2.5:3b`. Nếu đã cài Qwen3 4B Instruct 2507 hoặc Qwen3 4B, launcher thử các bản đó trước. Có thể đặt `set ROC_MODEL=qwen2.5:3b` trong CMD rồi chạy `Start_AI.bat` cùng cửa sổ.
3. Với MuMu, bật ADB nội bộ cho giả lập của bạn. Đặt [platform-tools](https://developer.android.com/tools/releases/platform-tools) cạnh `Start_AI.bat`. Mặc định cổng ADB là 16384. Nếu cổng khác, chép `mumu_port.example.txt` thành `mumu_port.txt` và sửa số trong tệp. Chỉ chấp nhận kết nối với thiết bị của bạn.
4. Mở `Start_AI.bat`, chờ thấy `ROC Classic 5.6` và `Ready`. Giữ cửa sổ mở. Khi dùng MuMu, chờ thêm `port ready`. Nạp `v5.lua` một lần.
5. Có thể mở `Try_AI.bat` để thử chat ngoài game. Gõ `Alex: hello` hoặc `Blair: yo`, dùng `/screen` để thử 16 lượt dựa trên ảnh, `/check` để thử chuỗi hội thoại dài hơn hoặc `/memory` để thử trí nhớ khi hai người đổi chủ đề và đính chính. Gõ `/bye` để thoát. Bài thử từ khóa chỉ kiểm tra một phần nội dung. Hãy đọc cả câu trả lời.

## Nhiều cửa sổ MuMu

Nếu chạy nhiều giả lập của bạn, nhập đúng cổng ADB nội bộ của từng máy trong `mumu_port.txt` cạnh launcher, cách nhau bằng dấu phẩy hoặc xuống dòng. Tối đa 8 cổng. Xem cổng trong cài đặt của từng máy, tránh dùng giá trị phỏng đoán. Chờ từng dòng `port ready`. Nếu thiếu tệp cấu hình, dịch vụ chỉ dùng 16384. Không thay cổng HTTP 18765. Hộp thoại Connect_MuMu dùng để kiểm tra riêng một máy.

## Trạng thái nút 5

| Chữ hiển thị | Ý nghĩa |
|---|---|
| HEARD, THINK, READY | Đã chọn tin, đang hỏi dịch vụ, đã có câu trả lời |
| SENT | API trên máy trả về thành công với đúng nội dung và kênh. Chưa chứng minh người khác nhìn thấy |
| SKIP, STALE | Không có câu phù hợp hoặc ngữ cảnh đã đổi |
| UPDATE AI, CHECK AI | Đóng launcher cũ và mở lại đúng gói. CHECK AI cũng có thể do không đọc được trạng thái dịch vụ |
| PORT?, HTTP?, TIMEOUT, BUSY, MODEL? | Kiểm tra cổng từng máy, khả năng gọi HTTP, tình trạng chờ và Ollama |
| CHANNEL?, DENIED, CHANGED, NO ACK, SEND? | Không tìm được kênh công khai, bị từ chối, nội dung thay đổi, chưa nhận xác nhận hoặc API báo lỗi. Không tự gửi lại |
| SCOPE?, OUTPUT?, QUEUE?, DATA?, SIZE?, LLM? | Sai phạm vi, đầu ra, hàng đợi, dữ liệu, kích thước hoặc lỗi xử lý chưa phân loại |

Dòng `Generated` trong cửa sổ lệnh chỉ chứng minh dịch vụ đã xử lý yêu cầu. Số cuối là số dòng trả về. Khi báo lỗi chỉ cần cho biết trạng thái ở nút 5, mốc thời gian và phiên bản. Không gửi lịch sử chat riêng tư.

## Hội thoại và điều khiển

- Cài đồng bộ cả script lẫn dịch vụ. Protocol 2 nay kiểm tra thêm tài khoản, phiên, vòng chơi, kênh, lượt và người nhận. Dịch vụ cũ sẽ bị từ chối.
- Phím 5 bật tắt AI. Chỉ nhận tin công khai có trạng thái thành công trong RBXGeneral. Các kênh riêng, đội, kênh tự đặt và API cũ đều bị bỏ qua. Dịch vụ nói rõ mình tự động khi được hỏi. Không dùng ở nơi không cho phép bot.
- Khi cửa mở, bộ điều khiển theo đường qua cửa và chờ bằng chứng nhân vật đã về sảnh. Lệnh điều khiển tay, bị bắt, đổi nhân vật và đổi vai có thể hủy tác vụ.
- Điểm chọn PC dựa vào bàn phím trống, tầng và vật cản. Đường mới trả về được kiểm tra lại với mục tiêu hiện tại. Khi đi tuần cuối trận, Beast chọn vị trí quan sát bên trong.
- Trong Try_AI, gõ `/situations` để thử nhanh danh tính, hỏi về tự động hóa và yêu cầu cứu trong sảnh. Tên thử mặc định Nova có thể đổi bằng biến `ROC_TEST_NAME`. Trong game dùng tên tài khoản đang chạy. Có thể chọn model đã cài bằng `ROC_MODEL`.

## Thay đổi trong Classic 5.8

Phím 5 điều khiển chat. Khi AutoFarm bật, Beast có thể tiếp tục chơi dù chat tắt. Muốn tự chơi, tắt cả tự động và chat. Bản 5.8 giảm xung đột giữa các lệnh chạy, kiểm tra bước ngắn ở góc hẹp và tiếp tục tới cửa đã mở khi cần gạt biến mất. Dịch vụ chat vẫn ở phiên bản 5.6.

## Thay đổi trong Classic 5.7

- Dịch vụ chat vẫn hiển thị phiên bản 5.6. Client 5.7 dùng cùng giao thức 2.
- Head dùng Animator của nhân vật. Hai nút Worship tách riêng trong Moves.
- AutoFollow tạm chuyển sang AutoFarm khi người dẫn ngã. Sau khi họ đứng vững, bộ điều khiển tiếp tục theo đúng người đó. AutoFollow và Beast giữ hướng đáp khi qua cửa sổ.
- Beast ưu tiên khu vực chưa kiểm tra, hạn chế quay ngược qua cửa và cập nhật tầm nhìn khi di chuyển. Hai bản ghi so sánh có trong gói riêng ROC_Classic_Recorders.zip.

## Thay đổi trong Classic 5.6

- **AutoHide** dự đoán đường cắt ở góc tường, kiểm tra vật cản và nhả phím hack khi cần né. AutoFollow bật cả AutoHide và AutoHelp khi chọn người hoặc nhận lệnh `follow me`.
- **Beast** bắt đầu vung ở 6,5 studs nếu đường thoáng. Tầm trúng do game quyết định. Sau mỗi lần hạ đối thủ, 40% trường hợp thử buộc ngay khi đủ gần, 60% chờ 0,28–0,66 giây rồi kiểm tra lại.
- **Chat** chỉ tự gọi cứu bằng `save` hoặc `help`, có thể kèm tên và `pls`. Nhân vật không tự làm emote khi chờ hoặc trả lời. Ở sảnh, nhân vật có thể quay ngắn một lần khi đang rảnh.
- **Beast** kiểm tra riêng tầm nhìn và khoảng trống để chạy. Đường thoáng thì bám theo đoạn ngắn đã kiểm tra. Lúc đợi tính đường vòng, nhân vật thử đi dọc tường để qua góc hẹp và tạm tránh hướng vừa bị kẹt. Khi tuần tra, các bàn phím của cùng một PC được tính là một điểm đến.
- **AutoFarm** kiểm tra cả mặt bàn và chỗ trống. Khi đã vào đúng bàn phím, tiến độ được đọc ngay trong lượt quan sát. Nếu tín hiệu bấm chỉ xuất hiện lúc bắt đầu, nhân vật có thể tiếp tục khi vẫn ở đúng chỗ, thanh tiến độ còn tăng và không có người khác dùng máy. Khi có người cùng hack, script kiểm tra tín hiệu riêng của mình. Nguy hiểm, cứu đồng đội và điều khiển tay vẫn có thể ngắt thao tác.
- **AutoFollow** điều chỉnh mức di chuyển theo vận tốc của người dẫn trên đoạn đường ngắn, bằng phẳng và thông thoáng. Nếu mất tín hiệu bàn phím trong thoáng chốc, nhân vật chờ xác nhận trước khi rời máy.
- **Hội thoại** dùng lại lời đính chính của đúng người khi họ hỏi lại, kể cả lúc dịch vụ đang chạy ở chế độ rút gọn. Model vẫn có thể nhớ sai hoặc diễn đạt chưa tự nhiên.

## Tính năng đang dùng

- Beast tự tìm mục tiêu trong tầm nhìn. Khi mất dấu, Beast kiểm tra chỗ nhìn thấy lần cuối rồi tuần tra PC và cửa. Lệnh nhắm đích danh người chơi vẫn được ưu tiên. Trong free round, Beast tiếp tục đi theo người đã yêu cầu.
- Khi đưa người vào pod, Beast kiểm tra dây nối và chỗ trống, nhả E sau mỗi lần thử và xác nhận đúng nhân vật đã bị giam. Nếu người chơi tỉnh lại hoặc pod đã có người, Beast sẽ đánh giá lại.
- Beast chỉ tự nhảy qua vật cản thấp khi thấy chỗ đáp an toàn. AutoJump trên di động tạm tắt trong lệnh di chuyển của Beast. Khi kết thúc, script khôi phục thiết lập đã thay đổi.
- AutoFarm và AutoFollow chọn chỗ trống gần PC, kiểm tra phản hồi thao tác của chính mình và đổi chỗ khi không bắt đầu được. Ở cửa thoát, nhân vật tiếp tục qua cửa nếu còn ở ngưỡng dù cờ Escaped đã bật. Điều khiển tay và bị bắt vẫn ngắt thao tác.

## Điều khiển

- AI Bot bật khi nạp. Phím **5** trên bảng chính bật hoặc tắt AI độc lập với AutoFarm. Bảng emote vẫn dùng số 5 để chọn ô thứ năm.
- **8** theo người đã chọn. Khi người dẫn đến cửa, AutoFollow dùng quy trình mở và thoát của AutoFarm. Người dẫn đi xa khỏi cửa thì quay lại theo họ. Nếu người dẫn thoát trước, nhân vật tiếp tục thoát khi có thể. Tình huống đồng đội bị nhốt và nguy hiểm vẫn được xét.
- Khi làm Beast, **Q** dành cho Runner. Tự tăng tốc cần đường thoáng, đang chạy cùng hướng, không cần nhảy và đủ khoảng cách. **Y** lần đầu mỗi trận Beast dùng locker ngẫu nhiên rồi trở lại chức năng cũ.
- Bảng đầu gồm Tilt Head, Typing, Head Sway, Head Sorry và Head Shake. Bảng 4 giữ Cancel, Overwhelmed, Freezing Hands, NoHead và Pray.
- Đã thêm 22 emote đầu từ V17 cho R6. Head Stretch giữ tay ở giây 2,15. Hai emote Robot giữ chuyển động thân gốc, Head Robot 2 phát ở tốc độ 0,8. Các động tác đầu còn lại dùng lớp khóa thân và tay chân của V17.
- Trong Moves, **Worship** ở ô 4 và **Worship 2** ở ô 5 thay Taunt. Mỗi nút phát một động tác độc lập. I beg U, NoHead và Head Robot 1 giữ tư thế cuối tới khi tắt.
- Trong Head Style, **Head Scratch** là tên mới của Guitar, vẫn phối GloveHold với Cough. Weapons → Effects → Music nằm ngay trước Main Emote. Có 15 bảng đầu đủ 75 ô rồi đến Main Emote ở bảng 16. Tổng cộng 21 bảng, mỗi bảng 5 ô. Wave vẫn ở Expressions.

## Chat và xử lý lỗi

Dịch vụ AI 5.5 vẫn dùng được với `v5.lua` mới qua giao thức 2. Tên `live.py` chỉ tệp chạy dịch vụ chat cục bộ.

- Dịch vụ xử lý từng lượt và giữ tối đa 6 yêu cầu chờ. Tin mới cùng người được ưu tiên. Khi cuộc trò chuyện đổi hướng, các câu trả lời cũ có thể bị hủy. Khi Roblox gửi quá chậm, hàng đợi được mở lại sau 10 giây. Tin đó không được gửi lại tự động để tránh trùng.
- Dịch vụ cho Ollama tối đa 15 giây sinh câu, tính cả lần sửa câu. Nếu chờ lâu hoặc có lỗi, chữ `compact` xuất hiện khi dịch vụ tạm rút ngắn ngữ cảnh trong 90 giây. Nếu hai lượt liên tiếp quá hạn và máy có sẵn `qwen2.5:3b`, dịch vụ chuyển sang model nhỏ cho đến lúc khởi động lại. Đặt `ROC_MODEL` để tắt chuyển tự động trong phiên.
- Nếu Ollama dừng, mở lại Ollama. Khi Ollama sẵn sàng, dịch vụ có thể xử lý lượt tiếp theo. Nếu cửa sổ Classic 5.6 đã đóng thì mở lại `Start_AI.bat`. Chế độ ngủ, tắt máy, hết bộ nhớ hoặc mất kết nối giả lập đều có thể ngắt phiên.


Phần hội thoại tự do do Qwen sinh. Các câu có đủ dữ kiện như tên tài khoản, trạng thái cửa và số máy dùng dữ liệu đã kiểm tra. LLM không có quyền thực thi lệnh. Một phản hồi chỉ vào bộ nhớ sau khi có xác nhận gửi thành công. Roblox chỉ bảo đảm chuyển tin người dùng tự nhập và gửi. Khi bị từ chối, script không chuyển kênh hoặc tìm cách vượt bộ lọc.

- **HTTP? [5]** báo môi trường chạy thiếu hàm HTTP. Chat cần gọi được địa chỉ loopback `127.0.0.1:18765`. Không cần mở cổng mạng LAN.
- Khi mất kết nối, hội thoại tự do tạm dừng. Lệnh game vẫn được xử lý. Tin đã quá hạn, bị ngắt, bị bộ lọc chặn hoặc mất ngữ cảnh có thể bị bỏ qua.

Script chuyển nội dung công khai cần thiết, mã tài khoản và người nói, tên hiển thị, trạng thái trận và một cửa sổ ngữ cảnh ngắn đến dịch vụ trên máy. Dịch vụ chỉ nghe 127.0.0.1. Không mở cổng ra Internet. Lịch sử đã xác nhận nằm trong RAM và chỉ được truy xuất trong 15 phút. Khởi động lại để xóa ngay. Phản hồi có thể trễ hoặc bị bỏ nếu trạng thái thay đổi.

`intent.json` hỗ trợ nhận dạng sắc thái ngắn. Xem `training/fit_intent.py` trong kho nguồn. `context.json` là trọng số bộ phân loại ngữ cảnh nhỏ được huấn luyện bằng 157 mẫu tổng hợp. Nó chọn chủ đề liên quan và hỗ trợ nhận biết khi nào nên viết hoa. `turns.json` chứa mạng phân loại 8 kiểu lượt thoại, gồm hỏi lý do, hỏi rõ, chất vấn, đính chính, hỏi lại chuyện cũ, chia sẻ, trêu và hội thoại thông thường. Mạng này được huấn luyện trên 3.176 mẫu tổng hợp và cung cấp gợi ý cho Qwen. Có thể tái tạo trong mã nguồn bằng `python train_turns.py` với scikit-learn. Gói chạy không cần thư viện này. Trọng số Qwen giữ nguyên. Chất lượng phụ thuộc model, tốc độ máy và dữ liệu game. Không có truy cập tra cứu Internet trong khi trả lời.
