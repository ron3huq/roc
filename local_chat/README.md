# ROC Local Chat

Dùng Windows 10/11, Python 3.9 trở lên (khuyên dùng 3.11 hoặc 3.12), Ollama và ít nhất một trong hai model qwen3:4b hoặc qwen2.5:3b. Không cần pip hay API key. Bản này không tự tải phần mềm. Nếu thiếu Python, cài từ [Python cho Windows](https://www.python.org/downloads/windows/) và bật Add Python to PATH. Kiểm tra bằng `py -3 --version` hoặc `python --version`.

## Cập nhật một lần

1. Dừng server cũ bằng Ctrl+C. Giải nén toàn bộ ZIP vào thư mục đang dùng, thay các file trùng tên và giữ thư mục platform-tools cùng cổng MuMu đã cấu hình. Cần có dialogue.py và places.json bên cạnh server.py. Dùng v5.lua mới.
2. Nếu chưa có ADB, tải [Android SDK Platform Tools cho Windows](https://developer.android.com/tools/releases/platform-tools), giải nén và đặt thư mục platform-tools cạnh Start_AI.bat. Chỉ bật ADB nội bộ trên giả lập của bạn. mumu_port.txt mặc định là 16384. Nếu cổng thay đổi, sửa số trong file này. Không cần mở cổng LAN hay bật root.
3. Nếu chưa có cả hai model, chạy `ollama pull qwen2.5:3b` một lần.

Khi khởi động, launcher thử qwen3:4b trước nếu đã cài, tắt thinking và thử một câu chào. Nếu lượt thử không dùng được hoặc mất hơn 5 giây sau khi làm nóng model, launcher thử qwen2.5:3b nếu có. Để ưu tiên bản 3B, mở CMD trong thư mục này, nhập `set ROC_MODEL=qwen2.5:3b` rồi chạy Start_AI.bat trong cùng cửa sổ. Dòng ROC dialogue 2 xác nhận đúng phiên bản. Dòng Model cho biết model đã chọn.

## Mỗi lần dùng

1. Mở MuMu và chạy Start_AI.bat một lần. Giữ cửa sổ mở. Launcher kiểm tra đúng cổng cục bộ trong mumu_port.txt mỗi 12 giây và tự thử kết nối lại. Không cần mở Connect_MuMu.bat hoặc Try_AI.bat.
2. Đợi cả `Ready on 127.0.0.1:18765` và `MuMu 16384: port ready` (số cổng theo cấu hình). Dòng đầu báo server đã sẵn sàng, dòng sau báo chuyển cổng thành công.
3. Dùng v5.lua trong gói mới. Bấm 5 để bật nếu chưa bật. Cơ chế cũ tự bật sau 45 giây đầu không nhấn bàn phím vẫn hoạt động. Kết nối cần môi trường hỗ trợ gửi HTTP POST tới loopback. Roblox LocalScript thông thường không có hàm request này. Nếu không thấy Chat kèm số giây trên server khi trò chuyện, hãy thử Try_AI trước, kiểm tra chuyển cổng và khả năng HTTP của môi trường. Lệnh hành động và câu hỏi trạng thái trận do v5 xử lý riêng nên không hiện trên server. Lỗi kết nối sẽ dùng thư viện cũ và thử lại sau khoảng 20 giây.
4. Tắt bot bằng 5. Dừng server bằng Ctrl+C. Để xóa chuyển cổng, thay PORT trong `adb -s 127.0.0.1:PORT reverse --remove tcp:18765` bằng số cổng MuMu đã nhập, sau đó tắt ADB nếu không dùng nữa. Có thể chạy `ollama stop qwen2.5:3b` để nhả bộ nhớ.

## Kiểm tra cài đặt

- `Chat ... | qwen` là câu từ mô hình. `local` dùng quy tắc có sẵn. `skip` bỏ qua. `fallback/speaker_label` có nhãn người nói, `fallback/truncated` bị cắt, `fallback/repeat` lặp ý, `fallback/ollama` lỗi dịch vụ. Không ghi nội dung chat ra console.
- Try_AI.bat là tùy chọn thử riêng trên Windows. Gõ /bye để thoát. Chuyển giữa thử nghiệm và game sẽ đặt lại phiên nhớ.

- File adb.exe cần nằm tại `platform-tools\adb.exe` tính từ thư mục giải nén nếu chưa thêm vào PATH.
- Dùng số cổng ADB mà MuMu hiển thị cho đúng phiên, không nhập số 18765 trừ khi chính MuMu báo như vậy. Nếu MuMu hiện 127.0.0.1:12345, chỉ nhập 12345. Đây là ví dụ.
- Khi Try_AI.bat trả lời và Start_AI.bat hiện Chat kèm số giây thì Ollama và server Windows đang trao đổi được. Phép thử này chưa xác nhận kết nối từ Android.
- Nếu phản hồi hiện [skip], mô hình chọn im lặng. [fallback] nghĩa là không có câu qua bộ lọc. Thử câu khác để kiểm tra.
- Không gửi lịch sử nhạy cảm. Câu hỏi và tên người chơi được xử lý cục bộ. Một số sở thích được ghi nhớ theo người nói trong phiên, không đảm bảo nhớ chính xác. Không có tìm kiếm web để xác minh thông tin mới.

## Thử hội thoại

    Alex: who's taking the last shot, messi or ronaldo?
    Alex: nah you're ignoring headers
    Blair: wait are we still talking football
    Alex: dude you sound like a commentator lol
    Alex: sorry, rough day

Mỗi lần chỉ một phiên. Server nhận mã và tên người nói, nội dung chat và vai trò hiện tại. Lịch sử ngắn lưu trong RAM, không ghi nội dung chat ra file. Các ứng dụng cục bộ có thể truy cập cổng này. Chỉ dùng trên máy và giả lập tin cậy. Câu trả lời có thể sai, phát hiện cảm xúc chỉ là ước đoán. Phần nhớ chứa cả phản hồi đã tạo nhưng có thể chưa kịp gửi. [skip] là chủ động im lặng, [fallback] là phản hồi không đạt bộ lọc.

## Lệnh trong game

Khi làm Beast, hit có nghĩa đánh người ra lệnh. Dùng hit Alex để chọn Alex. Cùng người ra lệnh có thể nói take him to the pod hoặc đưa thằng bị hit đi bắt đi trong lúc đuổi hay trong 25 giây sau khi đánh ngã, khi mục tiêu vẫn nằm và chưa bị bắt. Lệnh gộp mẫu là đánh Alex rồi đưa nó vào pod. Gõ stop để dừng. Khi chưa rõ đối tượng hãy nhắc lại lệnh kèm tên. Dùng tên đầy đủ nếu có nhiều tên gần giống. Cần trạng thái game, đường đi, dây và pod khả dụng. Câu nói do LLM tạo không chạy như lệnh.

## Hành vi của lệnh follow

- Follow qua chat là tạm thời. Khi đã ở gần và có đường nhìn, bot có thể hỏi một lần xem có thể rời đi chưa. Trả lời yes để quay lại AutoFarm, no để tiếp tục đi theo.
- Nếu mục tiêu đứng yên gần bot liên tục 60 giây (kể cả nếu yêu cầu ở lại), bot quay về AutoFarm. Sau khi hack hoặc di chuyển, bộ đếm bắt đầu lại từ 0. Không tính thời gian đi tới, leo tầng, hack, cứu người, lúc mục tiêu bị ngã hay khi người dùng tự điều khiển.
- Nếu mất nhân vật 10 giây, không rút ngắn khoảng cách đủ trong hơn 32 giây, người chơi rời server, thoát trận, trở thành Beast hay báo AFK, bot kết thúc lượt theo. AutoFarm hoạt động theo vai trò, chờ khi là Beast và dùng hành vi sảnh khi chưa vào trận.
- Follow tự chọn bằng phím 8 không dùng giới hạn AFK trên. Tự chọn mục tiêu khác sẽ hủy quyền điều khiển của lệnh cũ. Lệnh stop chung dừng hẳn, khác stop following me.
- Bộ mẫu examples.jsonl gồm 75 cặp đã chọn từ gói 200k. Chỉ tra mẫu có từ khóa khớp, không huấn luyện lại mô hình. Bộ lọc có thể loại câu trùng, trả lời không phù hợp vẫn có thể xảy ra.

## Thử bản cập nhật

Trong Try_AI, nhập từng dòng với cùng tên người chơi. Thử lần lượt `Alex: where is cebu?`, `Alex: lol bro`, `Alex: u sounds like a bot`, rồi hỏi thêm một câu. Bot có thể bỏ qua tiếng cười. Sau khi bị chê nói cứng, bot ưu tiên một dòng trong 90 giây với riêng người đó. Chuyển sang Blair để thử cuộc trò chuyện khác.

Trong trận, `hit me then` và `capture me` từ cùng người đang bị đuổi có thể nối thành một yêu cầu. Khi đang là Beast, `hit Alex` kết thúc khi Alex ngã. Thêm `put him in a pod` để bot tiếp tục giam giữ. Khi tuột dây, bot kiểm tra lại mục tiêu và tiếp tục đuổi nếu họ đứng dậy. Nếu không có pod trống, bot chờ và kiểm tra lại. Chạm mốc 35 hay 40 giây không tự hủy cả lệnh. Bot dừng khi được yêu cầu dừng, bị điều khiển thủ công, đổi nhiệm vụ, mất vai trò hoặc mục tiêu, đổi nhân vật hay đổi bản đồ. Thao tác buộc dây cần thấy mục tiêu trên màn hình và môi trường phải hỗ trợ đầu vào. Dùng `stop chasing` để hủy. Khi thất bại, người vừa yêu cầu xử lý chính mình có thể nói `try again?` trong 20 giây nếu vẫn cùng nhân vật và bản đồ, chưa có lệnh mới và bot vẫn là Beast. Lệnh hành động do v5 xử lý trực tiếp, không chạy trong Try_AI.

## Nhịp hội thoại trong chế độ thường

Bot chờ khoảng 0,9 giây để gộp tin liên tiếp của cùng người chơi. Mỗi lượt có thể im lặng hoặc trả lời từ một đến ba tin. Từ tin thứ hai, bot chờ 2–4 giây và bỏ phần còn lại nếu có người chen lời. Lượt sau chỉ ghi nhớ phần script đã gửi thành công. Độ trễ của Roblox có thể ảnh hưởng thời điểm tin xuất hiện.

Trong Try_AI.bat, thử nhập lần lượt “Alex: where is france?”, “Alex: what do u even know?” và “Alex: ronaldo clears messi in the ucl”. Đây là ba ví dụ dùng quy tắc có sẵn để kiểm tra nhịp một, hai và ba tin. Thử thêm câu mới của bạn để đánh giá Qwen. Dòng thời gian chỉ tính lúc chờ server. [silent] chỉ hiện trong cửa sổ thử.

## Thử bối cảnh

Trong Try_AI, dùng cùng tên người gửi khi thử những câu nối tiếp nhau. Thử xen kẽ Alex và Blair để xem câu trả lời thay đổi theo chuyện từng người vừa nói. Các dòng dưới đây dùng ví dụ trong chat, không gửi vào Roblox.

    Alex: watch this
    Blair: i'm having a bad day
    Alex: i fell
    Blair: i fell
    Alex: if u could live anywhere where u going
    Alex: just tell me where
    Alex: wait u actually believe that or u just talking
    Alex: do u actually live there

Bộ nhớ từng người nằm trong RAM, tự xóa sau 10 phút không có tin mới khi có người gửi tiếp hoặc khi đổi phiên. Bot chỉ nhận phản hồi về những tin đã gửi ở lần gọi tiếp theo. Tùy Roblox, một tin đã gửi có thể bị lọc. Không đưa thông tin liên hệ vào chat. Khi test, nhãn local chỉ các quy tắc và dữ liệu cục bộ, qwen là câu từ mô hình. Các ví dụ hội thoại định hướng giọng điệu, không huấn luyện lại trọng số Qwen.

Dữ liệu địa lý trong places.json gồm tên, thủ đô và châu lục từ countries-list 3.1.1, kèm giấy phép MIT trong countries-LICENSE.txt. Dữ liệu này không cập nhật trực tiếp. Gõ python -B -m unittest từ thư mục gói để chạy các bài kiểm thử hội thoại với mô hình giả lập.
