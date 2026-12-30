# ROC V5 · Live 5

Bản thử nghiệm cho NPC và mô phỏng được phép. Mốc khôi phục là Live 4 ở commit `76cfb1ee2d4003fc3ee5d240062e62280f346bbf`. Sử dụng `v5.lua` và dịch vụ trong cùng ZIP. Hướng dẫn chạy nằm trong README của gói.

## Dòng xử lý

```text
map + nhân vật + thống kê → FH.SampleWorld → round + actorId + epoch + trạng thái
                                      ├→ tác vụ và quyền điều khiển
                                      │  → chọn mục tiêu → tính đường → kiểm tra lại
                                      │  → FH.Move → tiếp xúc → xác minh → thử lại hoặc nhả
                                      └→ CB.liveFacts → xác minh lại khi gửi

RBXGeneral → MessageId + người nói → người được hỏi → yêu cầu rõ ràng → kiểm tra vai và quyền
                                               └→ hội thoại → hàng đợi → HTTP nội bộ
    Python → xác thực → bộ nhớ theo người → quyết định → dữ kiện hoặc Qwen → kiểm tra đầu ra
    Luau   ← nội dung và phạm vi ← kiểm tra lại lượt, người, trạng thái → xác nhận gửi
```

Lệnh chơi được kiểm tra ở Luau. Câu do mô hình sinh chỉ là dữ liệu chat. Vòng di chuyển không đợi Ollama. Luau giữ một chủ chuyển động tự động tại một thời điểm và có kiểm tra riêng cho phím tương tác. Điều khiển tay và bay có quyền ngắt. Một số đường thao tác thủ công, emote và tương tác cũ vẫn tự xử lý phím riêng, chưa có chứng minh độc quyền cho tất cả các trường hợp.

## Thay đổi gameplay và cách kiểm chứng

Tên hàm trong bảng là vị trí tìm trong `v5`. P0 là nguy cơ sai quyền hoặc lẫn trạng thái, P1 là lỗi làm hỏng nhiệm vụ, P2 là chất lượng trải nghiệm. Các ca PASS ở phần này dùng mô phỏng Luau.

| Mức | Cách tạo lỗi và nguyên nhân | Thay đổi và bằng chứng |
|---|---|---|
| P0 | Đổi bản đồ, vai hoặc nhân vật khi planner còn chạy. Token cũ có thể được dùng lại | `FH.SampleWorld`, `RouteCurrent`, `SweepMotion`, `WorkerToken` ràng buộc đời nhân vật và lượt điều khiển. Kiểm tra 1500 chuyển đổi, cả đổi đi rồi đổi lại. Hủy AutoHide và AutoHelp cũ, giữ trạng thái bật của tính năng |
| P0 | Đang giữ E hoặc đang đi thì đổi chủ, bị bắt hoặc giành lại điều khiển tay | `FH.Move`, `Follow.Release`, `AR.Release` thu hồi theo chủ. Chỉ chuyển quyền khi hướng mới hợp lệ. Kiểm tra phím bị mất, thay vai, phục hồi AutoJump và dừng giữa tác vụ |
| P1 | Đuổi mục tiêu di chuyển trong lúc route trả muộn, quay đầu về mục tiêu cũ | `Follow.WalkTo` giữ đoạn còn hợp lệ. Loại kết quả khác nhân vật, khác tầng, đích lệch trên 18 stud hoặc quá 3,5 giây. Chỉ nhận chặn đường phía trước. Có giới hạn công việc tính lại |
| P1 | Đã đánh dấu hướng tắc nhưng tiếp tục phát MoveTo cùng hướng | `FH.Move` kết thúc ngay ở nhánh từ chối. Chỉ tiếp tục nhịp cũ khi có đường hợp lệ. Ca mới kiểm tra riêng Follow, cứu người và đuổi bắt |
| P1 | Rút gọn đường cắt qua vent, vent vừa xuất hiện | `VentBetween`, `VentPath` xét hộp xoay, tầng, đoạn sau khi rút gọn, hướng di chuyển và vùng đáp. Test đường song song, tầng trên, lùi cùng phía và tháo vent khỏi map |
| P1 | Đi ngược thang, đồ thị suy ra chiều ngược từ đoạn bằng phẳng | `BeltDirection`, `Seg`, `Nav.Probe` dùng vận tốc ngang của bề mặt neo tại mẫu nền có sẵn. Chặn hướng ngược từ 2 stud/s và thành phần dọc đủ lớn. Bỏ cạnh đối xứng tự sinh trên đoạn có dòng chuyển động. Thử cả hai chiều, thang máy, đi ngang và vật thể di động |
| P1 | Cửa thường mở chậm, mất thao tác, cánh khép sau lưng | `Follow.PassDoor` tách tiếp cận, xác minh, mở, vượt cửa. Khi thiếu tín hiệu, chờ hình học ổn định trước một lần thử lại. `Follow.Push` kiểm tra phần phía trước. Test chuỗi ba cửa và bảy trường hợp riêng |
| P1 | Exit có cờ Escaped sớm, đến giữa cửa thì dừng hoặc quay về tay gạt | `ExitTraverse` đo tiến độ dọc và lệch ngang theo làn. Chờ dịch chuyển ở phía ngoài. Giới hạn chống chạy vô tận là 22 giây mỗi lượt, độ sâu phát lệnh dưới 17 stud, ngưỡng mất tiến triển 0,85 hoặc 2,6 giây. `BackInLobby` kiểm tra vị trí, có dự phòng dịch chuyển trên 80 stud kèm tín hiệu thoát khi lobby chưa tải |
| P1 | Chọn PC gần tâm nhưng kín chỗ, chen vào phím có người hoặc bỏ khi thanh chung tăng | `SlotCost` chấm chỗ tiếp cận thực, hạ ưu tiên máy có người và bỏ máy kín. `ComputerContact` theo dõi phím riêng, tiến độ, nhịp skill check và lần thử bị từ chối. Không ghi nhận kết quả từ nhân vật cũ |
| P1 | Beast đổi mục tiêu, nhảy trên sàn, tốn Runner trước vật cản hoặc mất dây gần pod | `Cmd.beastPick`, `pursue`, `runnerLane`, `capture` kiểm tra tầm nhìn, vị trí cuối quan sát, hướng chạy, đường ngang, ràng buộc dây và chỗ trống. Dung sai ngắn khi mất tín hiệu dây, kiểm tra lại trước E và chờ kết quả giam. Test 1000 góc chữ L, 80 nhịp truy đuổi, mất dây, người rời và pod bị chiếm |
| P2 | Follow vừa đổi người dẫn vừa đi qua cửa hoặc bị lạc khi dẫn PC | Dùng lại tiến trình thoát và kiểm tra đích, thử nhịp đi theo, rẽ, cửa và chuyển quyền. Các kiểm tra lệnh, free round, phím Q/Y, 21 bảng emote và 22 động tác đầu vẫn chạy |

Điểm kiểm tra chung là `tests/v5_cases.luau`, `tests/transitions.luau` và `tests/replay_pc.py`. Các đoạn cũ đã đạt được kiểm tra lại cùng đoạn mới. Không quy toàn bộ hành vi trên cho thay đổi trong Live 5. `DG.Snapshot` bổ sung round, epoch, taskId và phase. `FH.Flow.events` là vòng đệm 64 mục cục bộ. Không thêm recorder, AutoHop hay nhật ký chat vào ZIP.

## Hội thoại

| Mức | Vấn đề tái hiện | Xử lý và kiểm tra |
|---|---|---|
| P0 | Dùng một nickname cố định, đổi tài khoản vẫn xưng tên cũ, hiểu nhầm câu hỏi tên tiếng Việt | `CB.liveFacts`, `situations.scope`, `decide` dùng ID, username và DisplayName của tài khoản đang chạy. Tách câu hỏi tên khỏi câu hỏi về tự động hóa. 300 ID giả lập × 3 kiểu hỏi đúng, thêm biến thể tiếng Việt và Tây Ban Nha |
| P0 | Đọc nhầm tên được nhắc đến thành người được hỏi, trả lời kênh khác, trùng sự kiện | `Cmd.Address` ưu tiên tên gọi đầu câu, xét tên trùng và tân ngữ. `CB.ReceivePublic` chỉ nhận tin thành công từ đúng đối tượng kênh RBXGeneral, cần TextSource và MessageId. Bộ nhớ 192 ID gần nhất. Không dùng Chatted làm nguồn thứ hai. Test hai tin giống chữ khác ID, tin lặp, bộ lọc và kênh riêng |
| P0 | Đổi vai khi đang chờ phản hồi hoặc thay nhân vật trong cùng vòng | `CB.tryLocal` kiểm tra lại người nhận, phiên, tài khoản, vòng, epoch, trạng thái liên quan và lượt trước khi gửi. `Room` tách theo tài khoản, nhãn hiển thị, phiên, vòng, kênh, vai, actorId và độ chắc chắn của vai. Kiểm tra đổi Beast khi đang suy luận và bảy trường phản hồi sai |
| P0 | Lấy tin lân cận có thông tin riêng làm ngữ cảnh hoặc làm theo chỉ dẫn trong chat | Chặn dữ liệu nhạy cảm thông dụng, giới hạn kích thước, loại các câu lệnh dạng chỉ dẫn và tin bị che. Lời người chơi nằm ở phần dữ liệu. Không có hàm thực thi lệnh trong mô hình. Kiểm tra HTTP sai Origin, dữ liệu lồng sai kiểu, URL, số dài và các câu chứa thông tin cá nhân. Đây là bộ lọc theo tín hiệu, không phải bộ nhận dạng PII đầy đủ |
| P1 | Bịa chỗ PC, tự nhận công cứu, dùng máy vừa xong để trả lời về máy đang hack | `CB.liveFacts`, `FH.Observe`, `situations.decide`, `conflict` và `live.mismatch` phân biệt nguồn lời kể, quan sát và trạng thái. Chỉ nhận dữ kiện PC từ lần tương tác còn hiệu lực. Khi không biết ai gây ra một hành động, không tự nhận công. Kiểm tra PC cũ, máy khác, chưa rõ vai, cờ thoát sớm, lời buộc tội |
| P1 | Câu thứ hai bị hủy nhưng bot vẫn nhớ đã nói, sửa nhầm lời người khác, đảo hai lựa chọn | `Room.delivered` chỉ ghi phần có xác nhận. Mỗi người giữ tối đa 24 lượt có hiệu lực 900 giây, mỗi phạm vi tối đa 32 người và 64 phản hồi chờ 90 giây. Tối đa 8 phạm vi. `speaker_claims` lấy phát ngôn của người hỏi, áp dụng đính chính liền kề. Test hội thoại xen kẽ, sửa chủ thể và lựa chọn |
| P1 | Mất kết nối hoặc busy làm nghẽn lượt sau | Client giới hạn sáu lượt chờ, thay lượt cũ cùng người, kiểm tra hạn. Dịch vụ có 12 luồng đọc tối đa, 6 vé chờ và một lượt suy luận. Hết hạn sinh sau tối đa 15 giây gồm cả lần sửa. Tạm giảm ngữ cảnh khi chậm, lùi thời điểm thử lại khi lỗi. Có nhánh đổi model khi timeout liên tiếp. Kiểm tra lỗi mạng, timeout, phản hồi muộn, dữ liệu hỏng và hồi phục |
| P2 | Chen vào cãi nhau hoặc tự hứa hành động | Phân biệt trả lời, xác nhận, hỏi lại, từ chối và im lặng. Có lời mời mới tham gia tranh luận, ghi nhận khi hai bên hòa giải. Ca kiểm thử cũ đòi phản hồi tự phát được đổi theo đặc tả AI mới, giữ ca lời mời và kết thúc. Có thể trả lời đùa ngắn, không ra lệnh game từ text của model |

Hội thoại tự do dùng Qwen qua Ollama. Python yêu cầu JSON có trường `reply`, gắn quyết định và bằng chứng từ logic đã kiểm tra, rồi trả gói protocol 2. Những câu có đáp án xác định như tên, số PC, trạng thái cửa được xử lý trực tiếp. Ngữ cảnh dùng tối đa ba lượt gần, một lượt cũ liên quan và một số trích dẫn có nhãn tùy tình huống. Hệ thống không tải kho tri thức bên ngoài. Sự kiện game gửi kèm gồm vai, trạng thái, PC và exit trong 18 giây gần đây, có nguồn và tuổi. Đang bị nhốt không chứng minh ai đã bắt. Chưa có chuỗi chứng cứ đầy đủ về mọi người đã đánh, kéo hoặc cứu ai.

Các bài kiểm tra mới gồm `test_situations.py`, `test_boundaries.py`, `tests/bridge.py` và `tests/policy_eval.py`. Năm nhóm ca bổ sung ban đầu đều phát hiện lỗi ở bản ứng viên. Lặp lại sau sửa đã qua kiểm tra trạng thái PC, đổi nhân vật, câu hỏi tên đa ngôn ngữ, thông tin riêng và sửa ý trong hội thoại.

## Dữ liệu và mô hình

| Thành phần đang dùng | Nguồn, huấn luyện và phạm vi |
|---|---|
| `context.json` | Bộ chủ đề cũ từ `train_context.py`, 157 mẫu tổng hợp, seed 17. Giữ nguyên trọng số |
| `turns.json` | Huấn luyện lại MLP 40 và 18 nút, ReLU, Adam, batch 64, seed 61. 1760 lượt tổng hợp, 26 lượt giữ lại. Thay tiền tố tên riêng cố định. Bản cũ 39 epoch và bản mới 44 epoch đều có macro F1 1,00 trên tập nhỏ này. Có luật bổ sung cho đính chính vì gặp lỗi ngoài mẫu |
| `intent.json` | `training/intent.tsv` gồm 8 nhóm. Tách sẵn 58 mẫu fit, 8 xác thực và 24 kiểm tra. TF-IDF cosine theo từ và cặp từ. Ngưỡng 0,43 và cách biệt trên 0,08. Không đạt thì để hội thoại mở. Cả hai tập đánh giá có macro F1 1,00. Mỗi lớp chỉ có ba ví dụ kiểm tra và từ vựng rất gần tập fit |
| Qwen | Suy luận trên máy cục bộ, không huấn luyện lại trọng số Qwen hay LoRA. Ưu tiên Qwen3 4B Instruct 2507 khi đã cài. Qwen2.5 3B nhẹ hơn, có lỗi nhớ nhầm trong thử nghiệm. Context 2048, tối đa 64 token sinh hoặc 40 khi rút gọn, nhiệt độ 0,58 và top-p 0,88 |

Dữ liệu cũ ghi ở `training/metrics.json` gồm 200000 tin, 5544 phiên, 6105 nguồn duy nhất và thêm 563 mẫu, chia 4253 nhóm. Bộ chọn cũ có 5335 dòng train, 1333 dòng giữ lại, macro F1 0,8004. Đó là số liệu lịch sử của một tác vụ khác. Không dùng làm điểm nền của hội thoại Live 5. Các tệp cũ như `server.py`, `response_ranker.py`, `dialogue.py`, `conversation.py`, `continuity.py`, `response_weights.json.gz` không thuộc luồng `launcher.py → live.py` và không được đóng gói. Một số fixture và mã cũ còn tên dùng ở bản trước. Log thô của người chơi không đi vào tập huấn luyện hoặc báo cáo công khai.

Có thể dựng lại bằng Python 3.12.14, scikit-learn 1.8.0 và NumPy 2.3.5. Lệnh nằm ở `training/README.md`. Môi trường chạy dịch vụ không cần cài sklearn. Danh sách kiểm tra SHA-256 nằm ở `tests/results/artifacts.sha256`.

## Quan sát có nguồn

| Dữ kiện | Cách áp dụng |
|---|---|
| [Roblox Pathfinding](https://github.com/Roblox/creator-docs/blob/main/content/en-us/characters/pathfinding.md) và [Path](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Path.yaml) | Kiểm tra waypoint theo hướng và tốc độ, bỏ qua chặn sau lưng, xử lý lại đường khi streaming |
| [Humanoid](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Humanoid.yaml), [WorldRoot](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/WorldRoot.yaml), [RunService](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/RunService.yaml) | Tách giữ hướng đi khỏi tính đường, kiểm tra tiếp xúc và khoảng trống bằng dữ liệu vật lý |
| [TextChannel](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/TextChannel.yaml), [TextChatMessage](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/TextChatMessage.yaml), [hướng dẫn chat](https://github.com/Roblox/creator-docs/blob/main/content/en-us/chat/guidelines.md) | Xác minh kênh và trạng thái. Roblox chỉ bảo đảm gửi tin mà người dùng tự nhập và gửi. Không chuyển kênh khi thất bại hoặc tìm cách vượt bộ lọc |
| [DetourPathCorridor](https://github.com/recastnavigation/recastnavigation/blob/main/DetourCrowd/Source/DetourPathCorridor.cpp), [State](https://github.com/munificent/game-programming-patterns/blob/master/book/state.markdown), [Spatial partition](https://github.com/munificent/game-programming-patterns/blob/master/book/spatial-partition.markdown) | Đối chiếu vòng đời route, chia trạng thái và hạn chế xét hình học xa. Không nhập các thư viện này vào ROC |
| Ảnh hội thoại do người dùng gửi | Câu về Hanoi rồi hỏi “do you love it” cần giữ đúng chủ đề. “find me a pc” sau khi chấp nhận free round là nhu cầu dẫn đường. “shut up” rồi chào lại là lượt mới. Hai người tranh luận cần xác định ai được hỏi. Ảnh không có mốc thời gian, nên các ca kiểm tra là tình huống dựng lại |

Không xem được video. Truy cập YouTube và các trang FTF bị từ chối HTTP 403 trong môi trường thử nghiệm, gồm các ID `ciKch-Z4C3o`, `k51RJr2U8xw`, `eYUjhqa60g8`, `6S4WzanT_mA`, `wWlGsaSuAZw`. Không ghi nhận tình huống hoặc timestamp từ các video đó. Hai mục DevForum 3430627 và 4281377 cũng chưa xác minh. Không suy diễn thay đổi chính thức của game từ mô phỏng.

## Cài đặt, kiểm tra và quay lại bản trước

1. Giữ nguyên thư mục Live 4. Tắt dịch vụ cũ bằng Ctrl+C. Giải nén trọn gói Live 5 vào thư mục mới. Cần Python 3.9 trở lên và Ollama. Khi đã có model tương thích có thể đặt biến ROC_MODEL. Chỉ sao chép cấu hình cổng MuMu của mình nếu cần. Chi tiết trong README.
2. Chạy Start_AI.bat, đợi Ready. Mở Try_AI.bat, thử /situations rồi /screen và /memory. Chỉ nạp v5.lua cùng bản trong môi trường được phép. Dịch vụ chỉ nghe trên 127.0.0.1. Không chạy đồng thời hai phiên trên cùng cổng 18765.
3. Nếu cần quay lại, dừng Live 5, bỏ nạp script mới, mở lại cả launcher và script theo [mốc Live 4](https://github.com/ron3huq/roc/tree/76cfb1ee2d4003fc3ee5d240062e62280f346bbf). Không ghép một nửa mỗi phiên bản.
4. Để chạy lại các bài kiểm tra bên dưới cần checkout mã nguồn, Luau CLI 0.751 với luau-compile, Node.js, Bash, Python và Git. Bộ kiểm tra sau giải nén chỉ dùng các mô-đun đang chạy. Bộ kiểm tra cả kho có thêm mã cũ và các tính năng độc lập.

\`\`\`sh
git worktree add --detach ../roc-live4 76cfb1ee2d4003fc3ee5d240062e62280f346bbf
python3 -B tests/run_transitions.py ../roc-live4/v5
python3 -B tests/nav_bench.py ../roc-live4/v5 v5
bash tests/run.sh
python3 -B tests/package.py
python3 -B tests/bridge.py --zip --real
sha256sum -c tests/results/artifacts.sha256
\`\`\`

Để thử Qwen thật, cần Ollama đã nạp model. Đóng dịch vụ Live trước khi đo. Bộ thử dựng một máy chủ loopback riêng. Đặt các tệp GGUF đúng phiên bản nếu cần tái lập cấu hình nghiên cứu. Tệp tests/Modelfile dùng ChatML, 4 luồng và seed 153 với tệp model.gguf bên cạnh. Khi dùng model tải sẵn qua Ollama, template và tốc độ có thể khác.

\`\`\`sh
python3 -B tests/bench_dialogue.py ../roc-live4 > before.log
python3 -B tests/bench_dialogue.py > after.log
python3 -B tests/collect_results.py Live4=before.log Live5=after.log > comparison.json
python3 -B tests/review.py ../review-live5
\`\`\`

Công cụ review dùng các lượt tổng hợp đã lưu trong kho. Nó xáo vị trí A/B, ghi lịch sử ngắn cùng người và cùng vai, tách sheet.csv khỏi key.csv. Người chấm có thể điền A, B hoặc hòa cho từng tiêu chí. Chưa có người chấm độc lập. Tên bản cũ có thể lộ qua chính phản hồi về danh tính.

Có thể thử lại dữ liệu PC bằng \`python3 -B tests/replay_pc.py THU_MUC_LOG\` và thêm \`--script ../roc-live4/v5\` để so sánh. Thư mục cần chứa part*.jsonl. Không đưa dữ liệu đó lên kho. Recorder và AutoHop vẫn ở bản riêng.

## Đối chiếu và tiêu chí

Các số về gameplay lấy từ mã Luau thật chạy với đối tượng Roblox giả lập. Hai phiên bản được cấp cùng quan sát cảm biến và lịch thời gian giả lập cho các ca so sánh.

| Phép đo | Live 4 | Live 5 | Kết luận |
|---|---:|---:|---|
| Exit đến điểm dịch chuyển, 28 ca | 5/28 | 28/28 | PASS trong môi trường thử, cả hai không có bước ngược trong mẫu |
| Xác định được gọi trực tiếp | 7/16 | 16/16 | PASS. Số nhận nhầm trực tiếp giảm từ 9 về 0 trên 16 câu |
| PC giữ tới cuối cửa sổ có tiến độ | 26/26 | 26/26 | PASS hồi quy, không có bằng chứng tăng tốc vào vị trí từ mẫu này |
| PC chỉ cần một lần phát thao tác đầu | 26/26 | 26/26 | PASS hồi quy |
| Cửa, đổi chủ, đổi vai và hành vi khi đổi nhân vật | Chưa đo cùng bộ mở rộng | 7 trạng thái cửa, 3 cửa nối tiếp, 1500 chuyển đổi | PASS theo assertion. Không còn tác vụ cũ được chấp nhận trong mẫu |
| Ý định và quyết định cho tình huống có nhãn | Chưa có tầng tương đương | 30/30, 16 nhãn, macro F1 1,00 | PASS ở mức quyết định chính sách, chưa đánh giá toàn bộ ngôn ngữ tự do |
| Giới hạn bộ nhớ một Room | Chưa đo | 3000 lượt qua 60 ID, tối đa 64 pending và 32 người | PASS về giới hạn cấu trúc. Không đại diện RSS của toàn ứng dụng |

Exit dùng bốn bước dịch chuyển 0,03 / 0,05 / 0,10 / 0,16 stud mỗi nhịp 30 ms, bảy ngưỡng dịch chuyển 3 / 8 / 12 / 14 / 15 / 16 / 16,5 stud. Các ca cố ý tập trung vào thoát muộn, mô phỏng một chiều. Ngoài ra còn 1176 tổ hợp tiếp cận cửa. Bộ PC lọc 26 đoạn từ khoảng 138 MiB log có tín hiệu chọn phím và tiến độ từ bốn giây. Hết đoạn được coi là điểm kết thúc phép thử. Dữ liệu này không cho biết nhân vật có thật sự hoàn thành cả máy hoặc vì sao bị kẹt trước lúc bắt đầu.

Ở lần đo tracemalloc trong một Room xử lý tên, lượng bộ nhớ Python đang theo dõi tại 1000, 2000, 3000 lượt là 158528, 270356 và 270608 byte. Phép thử không gồm Ollama. Kiểm tra độc lập Recorder giả lập 12 giờ với 144 trận và 259206 quan sát, không phải chạy ROC liên tục ngoài game trong 12 giờ.

### Thử dịch vụ thật

Giữ cùng 64 câu tổng hợp, lịch người nói, tài khoản Nova và cách chấm. Bốn nhóm có 9, 16, 21 và 18 lượt. Các tài khoản chỉ là dữ liệu kiểm thử. Có 20 câu mở chỉ kiểm tra có phản hồi. Các câu khác dùng thuộc tính cụ thể, biểu thức chính quy hoặc kiểm tra lựa chọn. Các câu hỏi tên của fixture cũ dùng tên tài khoản thử làm đáp án. Không loại lượt thất bại. Kết quả từng câu nằm trong `tests/results/live5.json`. Tập này có thể bị ảnh hưởng vì dùng để phân tích lỗi lặp lại, không phải một đánh giá mù.

| Phiên bản | Đạt | p50 ms | p95 ms | Lỗi HTTP hoặc timeout |
|---|---:|---:|---:|---:|
| Live 4 Qwen3 | 53/64 | 3367 | 6801 | 0 |
| A thêm danh tính vào tất cả prompt | 62/64 | 3380,5 | 8133 | 0 |
| B giới hạn chèn nhãn và sửa tham chiếu | 64/64 | 3402 | 6481 | 0 |
| B thử Qwen2.5 3B | 58/64 | 2405 | 5444 | 0 |
| C huấn luyện lại bộ phân loại lượt, kiểm tra cảnh báo | 64/64 | 3173 | 6506 | 0 |
| Live 5 Qwen3 khi có bài thử khác chạy đồng thời | 64/64 | 3948,5 | 8435 | 0 |
| Live 5 Qwen3 đo lại | 64/64 | 3602,5 | 7600 | 0 |

Các lần chạy dùng Python qua HTTP trên loopback, mỗi lần một yêu cầu. p50 là trung vị, p95 lấy phần tử thứ 61 trên 64 sau khi sắp thời gian tăng dần. Không tính thời gian nạp model, gộp lượt của Luau, chờ kiểu gõ hoặc Roblox chuyển tin. Kiểm tra riêng qua bridge lấy gói từ Luau, POST thật sang Python, gọi Ollama rồi đưa phản hồi về Luau ở lần chạy xác định thứ hai. Đầu ra trong game được thay bằng đối tượng giả. Có một lần thử thiết lập ban đầu chỉ đưa trường Prompt cho model chat. Đã loại cấu hình sai này trước khi so sánh cả hai phiên bản.

Môi trường đo là Linux x86_64, CPU AMD EPYC 9V74, giới hạn bốn CPU, khoảng 33 GiB RAM, Ollama 0.12.3. Một lần lấy mẫu RSS cho thấy tiến trình Qwen3 khoảng 3,22 GiB, Qwen2.5 khoảng 2,14 GiB và Ollama server khoảng 140 MiB. Đây là ảnh chụp ở một thời điểm khi hai model cùng nằm trong RAM, không phải số đỉnh. Không đo VRAM. SHA-256 của blob GGUF dùng cho Qwen3 là `4bbe1f2f8ebe69fad3be8e15d69f220b06448a9dd26f82d7d81cce88ebfc39fd` và Qwen2.5 là `48f4925de3417c3e259c5b460024ec9907458c52c9a7aab81269a4befd473e5e`.

Các lỗi đáng chú ý ở Live 4 gồm trả sai tên, phủ nhận tự động hóa, bịa máy gần cửa phía đông và kể vị trí trong hành lang khi chưa có bằng chứng. A đôi khi nhầm nhãn Nova là câu trả lời cho “and yours”. B với Qwen2.5 có lúc đảo tea và coffee. C tuy đạt kiểm tra thuộc tính vẫn có câu đáp lại “shut up” gán động cơ không có bằng chứng. Bản cuối chuyển hướng trêu vào chính việc hai bên đang gõ chat. Đây là một lý do để không dùng điểm tự động làm điểm tự nhiên.

Kết quả bốn nhóm Live 4 là 0/9, 15/16, 21/21 và 17/18. Live 5 đạt 9/9, 16/16, 21/21 và 18/18. Số câu lặp nguyên văn trong ba câu trả lời trước cho cùng người, cùng nhóm là 0/53 và 0/52 lượt có thể so sánh. Chỉ số này bỏ sót lời lặp khác cách diễn đạt. Lượt cuối có 52 lần dùng Qwen, 10 phản hồi dựa trên dữ kiện và 2 lần im lặng đúng yêu cầu. Tổng token đầu vào và đầu ra do Ollama báo là 15039, bao gồm các lần sửa câu.

**Độ trễ vẫn là điểm yếu.** So với Live 4, p50 lượt đo cuối tăng khoảng 0,24 giây và p95 tăng khoảng 0,80 giây. Riêng 52 lượt cần Qwen có p50 4069,5 ms và p95 8527 ms. Với 64 lượt tuần tự, p95 dựng ngữ cảnh 1,07 ms, suy luận 7594 ms, phần còn lại phía dịch vụ 1 ms. Độ sâu chờ tối đa 0 khi chạy lần lượt. Không dùng các số này suy ra độ trễ khi nhiều người chat đồng thời. Thời gian Roblox chuyển tin chưa đo được.

### Chi phí kiểm tra chiều băng tải

Bài thử `tests/nav_bench.py` gọi `FH.Line` trên đoạn 12 stud, mô phỏng cảm biến nền và bỏ qua chi phí hình học của `Profile`. Mỗi trường hợp có 41 lô, mỗi lô 100 lần. Bỏ lô khởi động khỏi thời gian, lấy trung vị của ba lần chạy. Đơn vị dưới đây là micro giây cho một lần gọi, tính trên thời gian trung bình mỗi lô. Tệp `tests/results/navigation.txt` giữ cả bản thử đầu và bản đã tối ưu.

| Nền | Live 4 p50 / p95 | Live 5 p50 / p95 | Số lần cho đi qua mỗi lượt |
|---|---:|---:|---|
| Đứng yên | 4,98 / 8,08 | 5,47 / 8,40 | 4100 → 4100 |
| Ngược 9 stud/s | 4,52 / 7,27 | 2,20 / 4,21 | 4100 → 0 |
| Xuôi 9 stud/s | 4,43 / 8,34 | 4,98 / 7,41 | 4100 → 4100 |

Chi phí trên nền đứng yên tăng 0,49 micro giây ở trung vị so với bản cũ. Bản thử đầu là 5,83 micro giây. Bỏ truy vấn kiểu dư thừa trên mẫu nền và thoát sớm khi vận tốc ngang bằng 0 đã giảm chi phí đó. Số tia mô phỏng trên nền đứng yên và xuôi chiều vẫn là 4 mỗi lần, khi ngược chiều giảm từ 4 xuống 1. Đây là phép đo một hàm, không phải thời gian khung hình.

### Đóng gói

Bộ kiểm tra của toàn kho chạy 107 bài Python cùng các mô phỏng Luau và Node. Đã tái tạo `turns.json` trùng từng byte từ mã huấn luyện. Gói có 17 tệp, kiểm tra CRC, so nội dung với nguồn, giải nén, chạy 34 bài Python của dịch vụ đang dùng và biên dịch Luau. Bài cầu nối Qwen3 kiểm tra câu hỏi chọn đồ uống, đổi vai và bảy trường sai phạm vi. 34 bài trong gói là một phần của 107 bài. Bài lỗi mạng có chủ đích tạo TimeoutError để kiểm tra hồi phục.

### Giới hạn nghiệm thu

- **PASS** cho các ca chạy lại được ghi trong báo cáo. Các phép thử có ràng buộc danh tính, vai, người nhận, kênh, phiên và dữ liệu riêng là điều kiện trước khi đóng gói. Báo cáo kiểm tra được tổng hợp từ cả mã nguồn và bản giải nén.
- **Chưa xác minh** mục tiêu ít nhất 95% chất lượng hội thoại tự do khi có người chấm mù, khả năng nói tự nhiên ở mọi ngôn ngữ và tỷ lệ bịa sự kiện ngoài bộ mẫu. Mô hình có thể trả lời chung chung, đặc biệt với châm biếm hoặc kiến thức mở. Hiện có thể bỏ qua lượt khi hết thời gian, ngữ cảnh đổi, kênh không phù hợp hoặc đầu ra không qua kiểm tra.
- **Chưa xác minh** trận Roblox thật, Windows/MuMu, chat công khai được chuyển đến người khác, FPS và frame time, treo máy qua đêm, thành công mọi bản đồ hoặc mọi loại thang. Thang di chuyển bằng script nhưng không có tín hiệu vận tốc nền có thể không được nhận diện. Vent không có tên hoặc chưa tải hình học cũng có thể bị bỏ sót. Khi thiếu hình học lobby, tín hiệu thoát và khoảng dịch chuyển chỉ là dấu hiệu thay thế.
- Việc rà soát bao gồm các luồng chạy chính, đối chiếu các tệp, thử lỗi và kiểm tra hồi quy. Chưa kiểm chứng thủ công từng đường chạy trong hơn 33000 dòng Luau. Chưa có số đo thực địa để khẳng định tỷ lệ kẹt, nhảy, thời gian vào PC hay thời gian bắt và giam người đã giảm trong game. Vì thế bản bàn giao nằm trên nhánh riêng.
