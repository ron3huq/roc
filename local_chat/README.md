# ROC Local Chat

Dùng Windows 10/11, Python 3.9 trở lên (khuyên dùng 3.11 hoặc 3.12), Ollama và ít nhất một trong hai model qwen3:4b hoặc qwen2.5:3b. Không cần pip hay API key. Bản này không tự tải phần mềm. Nếu thiếu Python, cài từ [Python cho Windows](https://www.python.org/downloads/windows/) và bật Add Python to PATH. Kiểm tra bằng `py -3 --version` hoặc `python --version`.

## Cập nhật một lần

Dialogue 5.1 dùng lại bộ chọn và trọng số của Dialogue 5. Khi Tango là Survivor, tin báo ngắn như `hit` sẽ được bỏ qua. Khi là Beast, vẫn nhận `hit` và `come hit me`. Nếu đã cài bản trước, dừng v5 và server cũ, giải nén **toàn bộ ZIP** rồi chạy lại Start_AI.bat và nạp v5.lua mới. Bạn giữ nguyên Ollama, platform-tools và mumu_port.txt.

1. Dừng server cũ bằng Ctrl+C. Giải nén toàn bộ ZIP vào thư mục đang dùng, thay các file trùng tên và giữ thư mục platform-tools cùng cổng MuMu đã cấu hình. Giữ tất cả tệp của gói cạnh nhau và nạp lại v5.lua mới. ZIP chỉ chứa mumu_port.example.txt để không ghi đè cổng riêng. Nếu chưa có mumu_port.txt, launcher dùng 16384. Muốn đặt cổng khác thì sao chép tệp mẫu thành mumu_port.txt và sửa số bên trong.
2. Nếu chưa có ADB, tải [Android SDK Platform Tools cho Windows](https://developer.android.com/tools/releases/platform-tools), giải nén và đặt thư mục platform-tools cạnh Start_AI.bat. Chỉ bật ADB nội bộ trên giả lập của bạn. mumu_port.txt mặc định là 16384. Nếu cổng thay đổi, sửa số trong file này. Không cần mở cổng LAN hay bật root.
3. Nếu chưa có cả hai model, chạy `ollama pull qwen2.5:3b` một lần.

Launcher chỉ dùng các model đã có trên máy. Nếu có bản Qwen3 4B Instruct 2507 được nhận diện, launcher thử bản đó trước, sau đó đến qwen3:4b với thinking tắt và qwen2.5:3b. Sau khi làm nóng, nếu câu chào thử không dùng được hoặc tốn hơn 5 giây thì launcher thử model tiếp theo nếu có. Để ưu tiên bản 3B, mở CMD trong thư mục này, nhập `set ROC_MODEL=qwen2.5:3b` rồi chạy Start_AI.bat trong cùng cửa sổ. Dòng ROC dialogue 5.1 xác nhận đúng phiên bản. Dòng Model cho biết model đã chọn.

## Bản di chuyển trước khi sửa ExitDoor

[ZIP gốc bd10033](https://github.com/ron3huq/roc/raw/bd100334b9c6ebd237a62b437215f9bece61aa7d/ROC_AI_60s.zip) và [mã v5 gốc](https://github.com/ron3huq/roc/blob/backup-before-exitdoor-bd10033/v5) là bản ngay trước lần sửa ExitDoor ở 489a8bc. Muốn so sánh đường đi, hãy giải nén ZIP cũ ở thư mục riêng và chỉ chạy một phiên bản mỗi lần. Bản cũ giữ nguyên chat thời đó và chưa có phần ghi.

## Mỗi lần dùng

1. Mở MuMu và chạy Start_AI.bat một lần. Giữ cửa sổ mở. Launcher kiểm tra đúng cổng cục bộ trong mumu_port.txt mỗi 12 giây và tự thử kết nối lại. Không cần mở Connect_MuMu.bat hoặc Try_AI.bat.
2. Đợi cả `Ready on 127.0.0.1:18765` và `MuMu 16384: port ready` (số cổng theo cấu hình). Dòng đầu báo server đã sẵn sàng, dòng sau báo chuyển cổng thành công.
3. Dùng v5.lua trong gói mới. Bấm 5 để bật nếu chưa bật. Cơ chế cũ tự bật sau 45 giây đầu không nhấn bàn phím vẫn hoạt động. Kết nối cần môi trường hỗ trợ gửi HTTP POST tới loopback. Roblox LocalScript thông thường không có hàm request này. Nếu không thấy Chat kèm số giây trên server khi trò chuyện, hãy thử Try_AI trước, kiểm tra chuyển cổng và khả năng HTTP của môi trường. Lệnh hành động và câu hỏi trạng thái trận do v5 xử lý riêng nên không hiện trên server. Lỗi kết nối sẽ dùng thư viện cũ và thử lại sau khoảng 20 giây.
4. Tắt bot bằng 5. Dừng server bằng Ctrl+C. Để xóa chuyển cổng, thay PORT trong `adb -s 127.0.0.1:PORT reverse --remove tcp:18765` bằng số cổng MuMu đã nhập, sau đó tắt ADB nếu không dùng nữa. Có thể chạy `ollama stop qwen2.5:3b` để nhả bộ nhớ.

## Bản ghi riêng

Để ghi đường đi, dùng **v5_record.lua** thay cho v5.lua. Tệp này có sẵn toàn bộ v5. Xem [GUIDE.md](GUIDE.md) để cài AutoHop, lịch hai ván mỗi chế độ, xem lại chuyển động và gửi đúng tệp. Bản thường không bật ghi hoặc chuyển server.

## Điều khiển bản 5

- Khi bị bảo im lặng, Tango có thể đáp một câu ngắn theo tình huống. Các lệnh mute và unmute chỉ áp dụng cho người nói. Câu hỏi mới vẫn được xử lý sau một lần cãi nhau.
- Bảng Effect và Weapon nằm trước Music. Khi tới PC, bot ưu tiên điểm tương tác được chọn và thử đổi góc nếu không tiến tới được. Khi qua ExitDoor, bot nhắm vào bên trong vùng thoát. Beast ưu tiên đi bộ, hạn chế nhảy ở bậc thấp, kiểm tra hướng thang cuốn nếu nhận được dữ liệu hướng chạy của bề mặt.

- Bật chế độ chat bằng phím 5 và AutoFarm bằng phím 0 nếu chúng đang tắt. Khi cả hai bật và không có mục tiêu Follow được chọn thủ công, Beast tự tìm người chơi trong trận. Phím 8 để chọn Follow vẫn là chức năng riêng.
- Beast hỏi lại khi nghe “free round?” hoặc “is this a free round?”. Chỉ người vừa hỏi mới được chọn bằng “yes pls”, “free round”, “no” hoặc “play normal”. Sau 22 giây không có lựa chọn, bot quay lại chế độ trước câu hỏi. Việc trả lời rõ ràng có thể kích hoạt hành vi của Beast trong ván đó cả khi AutoFarm tắt.
- Khi chơi tự do, Beast đi theo người hỏi và đứng cách họ vài bước. Nếu mất mục tiêu hoặc người đó thoát, Beast giữ thỏa thuận và ngừng đuổi. Người hỏi có thể chuyển lại bằng “play normally now”. Lệnh tự nguyện như “come hit me” vẫn dùng được. Lệnh đánh người thứ ba bị từ chối trong ván tự do.
- Khi chơi bình thường, Beast ưu tiên người còn trong trận, ở gần, cùng tầng hoặc đã ngã. Một mục tiêu bị kẹt đường nhiều lần có thể được bỏ qua tạm thời. Sau mỗi lượt, Beast kiểm tra lại các mục tiêu. Lệnh trực tiếp có ưu tiên và có thể bị ngắt khi bạn tự điều khiển. Nhắn “stop” để dừng các lệnh và chế độ tự động, hoặc tắt chat bằng phím 5 để dừng Beast tự chơi. Chế độ Survivor của AutoFarm có công tắc riêng.
- Khi làm Beast, Q dành cho perk trong game. Lúc đuổi, bot chỉ thử Runner nếu nhận được đúng tên perk, đang chạy đúng hướng trên mặt đất, đủ khoảng cách và đường phía trước không yêu cầu nhảy. Bot tránh dùng trong free round. Khi thiếu thông tin hồi chiêu, mã đợi khoảng 20 giây trước lần thử tiếp và hạn chế tự nhảy khoảng 3 giây sau lần bấm. Đây là thời gian ước tính.
- Lần bấm Y hợp lệ đầu tiên mỗi ván Beast chọn một locker ngẫu nhiên trong bản đồ hiện tại. Sau đó Y tiếp tục vòng cửa thoát và bảng giao dịch tại vị trí cũ. Nếu chưa có locker phù hợp, lần đầu dùng luôn vòng cũ. Survivor vẫn dùng Q và Y như trước. Quy tắc chặn dịch chuyển tay khi AutoFarm, AutoFollow, AutoHide, AutoRescue hoặc combo đang chạy vẫn áp dụng. Phím bị chặn không tiêu lượt.
- “get me then”, “catch me if u can” và “get Alex” là yêu cầu bắt và đưa vào pod khi làm Beast. “come hit me” chỉ yêu cầu đánh. Nếu chưa rõ mục tiêu, trả lời bằng tên hoặc “me” trong vòng 15 giây. Khi người đang bị nhốt gọi một Survivor khác đến “get me”, bot hiểu là cứu.
- “find me a PC”, “show me where the PC is” hoặc “where can i hack” yêu cầu dẫn đường. Beast đang chơi thường hỏi về free round trước. Bot đến gặp người hỏi, chờ khi họ tụt lại và có thể đổi máy khi máy cũ đã xong. Thử “wait”, “i'm lost”, “u lead”, “found it”. Vent được đánh dấu là tường dựa vào tên và hình học đã tải trên máy. Đường đi có thể thay đổi khi bản đồ tải thêm.
- Khi bị nhốt, bot ưu tiên gọi người đang hack. Nếu còn nhiều máu, nó cho họ thời gian hoàn tất máy sắp xong. Khi máu thấp, nó có thể gọi cả người đang rảnh. Bot chờ nếu có người đứng sát, đang đến gần hoặc vừa báo “omw”. Mỗi lần bị nhốt chỉ gửi tối đa một tin và cách lần gọi trước ít nhất 38 giây. Chế độ tắt tiếng và giới hạn khi phòng im lâu vẫn áp dụng.
- Khi đến ExitDoor, nhân vật dừng ở mép vùng tương tác rồi giữ E. Nếu game chưa ghi nhận, nhân vật thử nhích gần và bấm lại. Khi game đã ghi nhận thao tác, nhân vật tiếp tục giữ kể cả khi thanh tiến độ không hiện. AutoFollow có thể giúp mở cửa gần người đang theo. Bot kiểm tra cửa trước khi đi qua và ngừng chạy ra vào khi đường bị chặn. Kết quả thực tế còn tùy bản đồ, độ trễ và khả năng nhập phím của thiết bị.
- Nhân vật thích Ronaldo, nhạc Paramore và Haikyuu. Khi hai người cãi nhau, bot có thể góp một câu theo nội dung vừa nghe và rút lại câu chưa gửi nếu hai bên đã làm hòa. Không tự nhận đã chứng kiến một sự kiện chỉ vì có người kể. Khi người chơi hỏi tên, bot dùng biệt danh. Khi được hỏi trực tiếp về tự động hóa, bot trả lời thật. Trong sảnh, nhân vật thỉnh thoảng vẫy tay hoặc ăn mừng nếu đứng yên gần người vừa nói và game hỗ trợ emote. Không gửi lệnh emote qua chat nếu game không hỗ trợ.
- Bộ kiến thức có 194 chủ đề ngắn, thêm dữ liệu địa lý và phép tính trong v5. Thử “what is kinetic energy” rồi “give me an example” hoặc “what is the difference between mass and weight”. Những câu mở còn phụ thuộc mô hình Ollama đang chạy. Chat có thể hiểu nhầm hoặc trả lời sai và không tự cập nhật thông tin trực tuyến.

## Kiểm tra chất lượng

Trước khi vào game, mở Try_AI.bat và gõ `/check`. Bài thử tự chạy 21 lượt giữa Alex và Blair, bỏ thời gian chờ giữa các dòng để dễ đọc. Có 17 mục kiểm tra bằng từ khóa. Những câu còn lại dùng để bạn tự đánh giá cách nói và lập luận. Gõ `/bye` để thoát. Chạy thử tạo phiên nhớ mới.

- `ranker/...` là câu chọn bằng mạng nhỏ đã huấn luyện cho 24 tình huống trò chuyện. Tệp response_weights.json.gz chứa trọng số, không cần cài thêm thư viện.
- `local` là câu dựa trên dữ liệu hoặc quy tắc trong máy. Một số sở thích như Haikyuu hay boba dùng để xây dựng nhân vật nhất quán.
- `qwen` và `qwen/retry` là câu do mô hình ngôn ngữ sinh. Khi câu đầu có vấn đề và còn đủ thời gian, server có thể thử lại một lần. Gói này không thay trọng số Qwen.

Script có thể gửi tối đa tám câu gần đây trong 32 giây đến server cục bộ để phân biệt người nói và nhận ra câu đùa nối tiếp. Các nhãn người khác chỉ có nghĩa trong lượt đó. Không đưa nội dung riêng tư vào chat. Các lệnh hành động do script xử lý riêng. Phản hồi nhận lệnh được kiểm tra lại trước khi gửi, nên lệnh vừa hủy hoặc hoàn tất nhanh có thể không có câu xác nhận. Không suy ra đã làm xong từ lời nhận lệnh.

## Kiểm tra cài đặt

- `Chat ... | qwen` là câu từ mô hình. `local` dùng quy tắc có sẵn. `skip` bỏ qua. `fallback/speaker_label` có nhãn người nói, `fallback/truncated` bị cắt, `fallback/repeat` lặp ý, `fallback/ollama` lỗi dịch vụ. Không ghi nội dung chat ra console.
- Try_AI.bat là tùy chọn thử riêng trên Windows. Gõ /bye để thoát. Chuyển giữa thử nghiệm và game sẽ đặt lại phiên nhớ.

- File adb.exe cần nằm tại `platform-tools\adb.exe` tính từ thư mục giải nén nếu chưa thêm vào PATH.
- Dùng số cổng ADB mà MuMu hiển thị cho đúng phiên, không nhập số 18765 trừ khi chính MuMu báo như vậy. Nếu MuMu hiện 127.0.0.1:12345, chỉ nhập 12345. Đây là ví dụ.
- Nhãn qwen trong Try_AI.bat xác nhận server nhận được phản hồi từ Ollama. Phép thử này chưa xác nhận kết nối từ Android.
- Nếu hiện [silent], xem nhãn ngay dưới. skip là bỏ qua. fallback là không có câu hợp lệ, model lỗi hoặc quá hạn.
- Không gửi lịch sử nhạy cảm. Câu hỏi và tên người chơi được xử lý cục bộ. Một số sở thích được ghi nhớ theo người nói trong phiên, không đảm bảo nhớ chính xác. Không có tìm kiếm web để xác minh thông tin mới.

## Thử hội thoại

    Alex: who's taking the last shot, messi or ronaldo?
    Alex: nah you're ignoring headers
    Blair: wait are we still talking football
    Alex: dude you sound like a commentator lol
    Alex: sorry, rough day

Mỗi lần chỉ một phiên. Server nhận mã và tên người nói, nội dung chat và vai trò hiện tại. Lịch sử ngắn lưu trong RAM, không ghi nội dung chat ra file. Các ứng dụng cục bộ có thể truy cập cổng này. Chỉ dùng trên máy và giả lập tin cậy. Câu trả lời có thể sai, phát hiện cảm xúc chỉ là ước đoán. Các lựa chọn của bot chỉ được ghi nhớ sau khi có xác nhận gửi. Roblox vẫn có thể lọc tin sau đó. Câu hỏi ngoài dữ liệu có thể bị bỏ qua hoặc trả lời sai.

## Lệnh trong game

Khi làm Beast, hit, come hit me và can u come here and hit me đều yêu cầu đánh người ra lệnh. Dùng hit Alex để chọn Alex. Cùng người ra lệnh có thể nói take him to the pod hoặc đưa thằng bị hit đi bắt đi trong lúc đuổi hay trong 25 giây sau khi đánh ngã, khi mục tiêu vẫn nằm và chưa bị bắt. Lệnh gộp mẫu là đánh Alex rồi đưa nó vào pod. Gõ stop để dừng. Khi chưa rõ đối tượng hãy nhắc lại lệnh kèm tên. Dùng tên đầy đủ nếu có nhiều tên gần giống. Cần trạng thái game, đường đi, dây và pod khả dụng. Câu nói do LLM tạo không chạy như lệnh.

## Hành vi của lệnh follow

- Follow qua chat là tạm thời. Khi đã ở gần và có đường nhìn, bot có thể hỏi một lần xem có thể rời đi chưa. Trả lời yes để quay lại AutoFarm, no để tiếp tục đi theo.
- Nếu mục tiêu đứng yên gần bot liên tục 60 giây (kể cả nếu yêu cầu ở lại), bot quay về AutoFarm. Sau khi hack hoặc di chuyển, bộ đếm bắt đầu lại từ 0. Không tính thời gian đi tới, leo tầng, hack, cứu người, lúc mục tiêu bị ngã hay khi người dùng tự điều khiển.
- Nếu mất nhân vật 10 giây, không rút ngắn khoảng cách đủ trong hơn 32 giây, người chơi rời server, thoát trận, trở thành Beast hay báo AFK, bot kết thúc lượt theo. Khi trở lại AutoFarm, hành vi Beast phụ thuộc chế độ chat và lựa chọn trong ván. Ở sảnh, bot quay về hành vi chờ trận.
- Follow tự chọn bằng phím 8 không dùng giới hạn AFK trên. Tự chọn mục tiêu khác sẽ hủy quyền điều khiển của lệnh cũ. Lệnh stop chung dừng hẳn, khác stop following me.
- Bộ mẫu examples.jsonl gồm 75 cặp đã chọn từ gói 200k. Khi có từ khóa phù hợp, server dùng mẫu làm ví dụ. Bộ chọn phản ứng được huấn luyện riêng từ các câu đã lọc trong dữ liệu. Bộ lọc có thể loại câu trùng, trả lời không phù hợp vẫn có thể xảy ra.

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
