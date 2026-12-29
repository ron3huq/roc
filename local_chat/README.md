# ROC v5 · Live 2

Bản này dựa trên `v5org`. Gói gồm `v5.lua` và dịch vụ hội thoại cục bộ. Recorder và AutoHop nằm ngoài gói.

## Cập nhật trên Windows

1. Đóng cửa sổ AI cũ bằng Ctrl+C. Giải nén cả ZIP. Giữ thư mục `platform-tools` và tệp `mumu_port.txt` nếu đã có. Bản mới dùng `live.py`, chạy từ `Start_AI.bat`.
2. Cần [Python](https://www.python.org/downloads/windows/) 3.9 trở lên và [Ollama](https://ollama.com/download/windows). Nếu chưa có model, mở CMD và chạy `ollama pull qwen2.5:3b`. Nếu đã cài Qwen3 4B Instruct 2507 hoặc Qwen3 4B, launcher thử các bản đó trước. Có thể đặt `set ROC_MODEL=qwen2.5:3b` trong CMD rồi chạy `Start_AI.bat` cùng cửa sổ.
3. Với MuMu, bật ADB nội bộ cho giả lập của bạn. Đặt [platform-tools](https://developer.android.com/tools/releases/platform-tools) cạnh `Start_AI.bat`. Mặc định cổng ADB là 16384. Nếu cổng khác, chép `mumu_port.example.txt` thành `mumu_port.txt` và sửa số trong tệp. Chỉ chấp nhận kết nối với thiết bị của bạn.
4. Mở `Start_AI.bat`, chờ thấy `ROC live 2` và `Ready`. Giữ cửa sổ mở. Khi dùng MuMu, chờ thêm `port ready`. Nạp lại `v5.lua` một lần. Tránh chạy hai bản cùng lúc.
5. Có thể mở `Try_AI.bat` để thử chat ngoài game. Gõ `Alex: hello` hoặc `Blair: yo`, dùng `/screen` để thử 16 lượt dựa trên ảnh, `/check` để thử chuỗi hội thoại dài hơn và `/bye` để thoát. Bài thử từ khóa chỉ kiểm tra một phần nội dung. Hãy đọc cả câu trả lời.

## Điều khiển

- AI Bot bật khi nạp. Phím **5** trên bảng chính bật hoặc tắt AI độc lập với AutoFarm. Bảng emote vẫn dùng số 5 để chọn ô thứ năm.
- **8** theo người đã chọn. Khi người dẫn đến cửa, AutoFollow dùng quy trình mở và thoát của AutoFarm. Người dẫn đi xa khỏi cửa thì quay lại theo họ. Nếu người dẫn thoát trước, nhân vật tiếp tục thoát khi có thể. Tình huống đồng đội bị nhốt và nguy hiểm vẫn được xét.
- Khi làm Beast, **Q** dành cho Runner. Tự tăng tốc cần đường thoáng, đang chạy cùng hướng, không cần nhảy và đủ khoảng cách. **Y** lần đầu mỗi trận Beast dùng locker ngẫu nhiên rồi trở lại chức năng cũ.
- Bảng đầu có Sail Fail. I beg U chuyển sang Effects. Bảng 4 gồm Cancel, Overwhelmed, Freezing Hands, NoHead và Pray. NoHead giữ tư thế cuối cho tới khi tắt. Bật lại để phát từ đầu. Guitar phối GloveHold với Cough. Music đứng sau Effects, trước Main Emote.

## Chat và xử lý lỗi

Hội thoại và phản hồi lệnh thông thường do model cục bộ sinh. Khi hỏi trực tiếp tên, dịch vụ đối chiếu với biệt danh Tango trong hồ sơ. Luau xử lý lệnh, phép tính và những tín hiệu cần phản ứng đúng lúc như hỏi xác nhận free round, dẫn đường hay cầu cứu. Câu do model tạo chỉ đi tới hàng đợi chat. Phím và hành động do logic trong game điều khiển.

- **LLM? [5]** báo dịch vụ chậm, sai phiên bản hoặc chưa kết nối. Kiểm tra Ollama, cửa sổ Ready, cổng giả lập và phiên bản ZIP. Khi có lượt tiếp theo, client tự thử lại.
- **HTTP? [5]** báo môi trường chạy thiếu hàm HTTP. Chat cần gọi được địa chỉ loopback `127.0.0.1:18765`. Không cần mở cổng mạng LAN.
- Khi mất kết nối, hội thoại tự do tạm dừng. Lệnh game vẫn được xử lý. Tin đã quá hạn, bị ngắt, bị bộ lọc chặn hoặc mất ngữ cảnh có thể bị bỏ qua.

Dịch vụ gửi câu chat, mã và tên hiển thị người nói, một số câu xung quanh và trạng thái trận tới tiến trình cục bộ. Ollama nhận phần ngữ cảnh chọn lọc trên cùng máy. Dịch vụ giữ tối đa 24 lượt đã xác nhận mỗi người trong bộ nhớ và dùng lại trong vòng 15 phút. Không ghi nhật ký hội thoại ra tệp. Gõ nhiều câu liên tiếp có thể gộp thành một lượt.

`context.json` là trọng số bộ phân loại ngữ cảnh nhỏ được huấn luyện bằng 157 mẫu tổng hợp. Nó chọn chủ đề liên quan và hỗ trợ nhận biết khi nào nên viết hoa. Trọng số Qwen giữ nguyên. Chất lượng phụ thuộc model, tốc độ máy và dữ liệu game. Không có truy cập tra cứu Internet trong khi trả lời.
