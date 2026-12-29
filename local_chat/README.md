# ROC v5 · Live 4

Bản này dựa trên `v5org`. Gói gồm `v5.lua` và dịch vụ hội thoại cục bộ. Recorder và AutoHop nằm ngoài gói.

## Cập nhật trên Windows

1. Đóng cửa sổ AI cũ bằng Ctrl+C. Giải nén cả ZIP. Giữ thư mục `platform-tools` và tệp `mumu_port.txt` nếu đã có. Bản mới dùng `live.py`, chạy từ `Start_AI.bat`.
2. Cần [Python](https://www.python.org/downloads/windows/) 3.9 trở lên và [Ollama](https://ollama.com/download/windows). Nếu chưa có model, mở CMD và chạy `ollama pull qwen2.5:3b`. Nếu đã cài Qwen3 4B Instruct 2507 hoặc Qwen3 4B, launcher thử các bản đó trước. Có thể đặt `set ROC_MODEL=qwen2.5:3b` trong CMD rồi chạy `Start_AI.bat` cùng cửa sổ.
3. Với MuMu, bật ADB nội bộ cho giả lập của bạn. Đặt [platform-tools](https://developer.android.com/tools/releases/platform-tools) cạnh `Start_AI.bat`. Mặc định cổng ADB là 16384. Nếu cổng khác, chép `mumu_port.example.txt` thành `mumu_port.txt` và sửa số trong tệp. Chỉ chấp nhận kết nối với thiết bị của bạn.
4. Mở `Start_AI.bat`, chờ thấy `ROC live 4` và `Ready`. Giữ cửa sổ mở. Khi dùng MuMu, chờ thêm `port ready`. Nạp lại `v5.lua` một lần. Tránh chạy hai bản cùng lúc.
5. Có thể mở `Try_AI.bat` để thử chat ngoài game. Gõ `Alex: hello` hoặc `Blair: yo`, dùng `/screen` để thử 16 lượt dựa trên ảnh, `/check` để thử chuỗi hội thoại dài hơn hoặc `/memory` để thử trí nhớ khi hai người đổi chủ đề và đính chính. Gõ `/bye` để thoát. Bài thử từ khóa chỉ kiểm tra một phần nội dung. Hãy đọc cả câu trả lời.

## Điểm mới ở Live 4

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
- Trong Moves, **Worship** chạy Worship 2 rồi nối ngay sang Worship cũ. Tắt giữa chừng sẽ hủy đoạn sau. Bật lại để xem từ đầu. I beg U, NoHead và Head Robot 1 giữ tư thế cuối tới khi tắt.
- Trong Music, **Head Scratch** là tên mới của Guitar, vẫn phối GloveHold với Cough. Weapons → Effects → Music nằm ngay trước Main Emote. Có 15 bảng đầu đủ 75 ô rồi đến Main Emote ở bảng 16. Tổng cộng 21 bảng, mỗi bảng 5 ô. Wave vẫn ở Expressions.

## Chat và xử lý lỗi

Cài đồng bộ `v5.lua` và dịch vụ Live 4. Nếu chỉ thay script trong game, máy tính vẫn chạy thời hạn chờ và bộ nhớ hội thoại của dịch vụ cũ.

- Dịch vụ xử lý từng lượt và giữ tối đa 6 yêu cầu chờ. Tin mới cùng người được ưu tiên. Khi cuộc trò chuyện đổi hướng, các câu trả lời cũ có thể bị hủy. Khi Roblox gửi quá chậm, hàng đợi được mở lại sau 10 giây. Tin đó không được gửi lại tự động để tránh trùng.
- Dịch vụ cho Ollama tối đa 15 giây sinh câu, tính cả lần sửa câu. Nếu chờ lâu hoặc có lỗi, chữ `compact` xuất hiện khi dịch vụ tạm rút ngắn ngữ cảnh trong 90 giây. Nếu hai lượt liên tiếp quá hạn và máy có sẵn `qwen2.5:3b`, dịch vụ chuyển sang model nhỏ cho đến lúc khởi động lại. Đặt `ROC_MODEL` để tắt chuyển tự động trong phiên.
- Nếu Ollama dừng, mở lại Ollama. Khi Ollama sẵn sàng, dịch vụ có thể xử lý lượt tiếp theo. Nếu cửa sổ Live 4 đã đóng thì mở lại `Start_AI.bat`. Chế độ ngủ, tắt máy, hết bộ nhớ hoặc mất kết nối giả lập đều có thể ngắt phiên.


Hội thoại và phản hồi lệnh thông thường do model cục bộ sinh. Khi hỏi trực tiếp tên, dịch vụ đối chiếu với biệt danh Tango trong hồ sơ. Luau xử lý lệnh, phép tính và những tín hiệu cần phản ứng đúng lúc như hỏi xác nhận free round, dẫn đường hay cầu cứu. Câu do model tạo chỉ đi tới hàng đợi chat. Phím và hành động do logic trong game điều khiển.

- **LLM? [5]** báo dịch vụ chậm, sai phiên bản hoặc chưa kết nối. Kiểm tra Ollama, cửa sổ Ready, cổng giả lập và phiên bản ZIP. Khi có lượt tiếp theo, client tự thử lại.
- **HTTP? [5]** báo môi trường chạy thiếu hàm HTTP. Chat cần gọi được địa chỉ loopback `127.0.0.1:18765`. Không cần mở cổng mạng LAN.
- Khi mất kết nối, hội thoại tự do tạm dừng. Lệnh game vẫn được xử lý. Tin đã quá hạn, bị ngắt, bị bộ lọc chặn hoặc mất ngữ cảnh có thể bị bỏ qua.

Dịch vụ gửi câu chat, mã và tên hiển thị người nói, một số câu xung quanh và trạng thái trận tới tiến trình cục bộ. Ollama nhận phần ngữ cảnh chọn lọc trên cùng máy. Dịch vụ giữ tối đa 24 lượt đã xác nhận mỗi người trong bộ nhớ và dùng lại trong vòng 15 phút. Không ghi nhật ký hội thoại ra tệp. Gõ nhiều câu liên tiếp có thể gộp thành một lượt.

`context.json` là trọng số bộ phân loại ngữ cảnh nhỏ được huấn luyện bằng 157 mẫu tổng hợp. Nó chọn chủ đề liên quan và hỗ trợ nhận biết khi nào nên viết hoa. `turns.json` chứa mạng phân loại 8 kiểu lượt thoại, gồm hỏi lý do, hỏi rõ, chất vấn, đính chính, hỏi lại chuyện cũ, chia sẻ, trêu và hội thoại thông thường. Mạng này được huấn luyện trên 1.760 mẫu tổng hợp và cung cấp gợi ý cho Qwen. Có thể tái tạo trong mã nguồn bằng `python train_turns.py` với scikit-learn. Gói chạy không cần thư viện này. Trọng số Qwen giữ nguyên. Chất lượng phụ thuộc model, tốc độ máy và dữ liệu game. Không có truy cập tra cứu Internet trong khi trả lời.
