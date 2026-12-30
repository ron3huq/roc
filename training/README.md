# Phân loại hội thoại Live 5

Dịch vụ Live 5 dùng ba tệp trong `local_chat/`. Chạy các lệnh sau tại thư mục gốc để dựng lại hai bộ phân loại được cập nhật. Bộ chủ đề `context.json` giữ nguyên từ Live 4. Xem thêm [báo cáo kiểm chứng](../LIVE5.md).

```sh
python3 -B training/fit_intent.py
OPENBLAS_NUM_THREADS=1 python3 -B local_chat/train_turns.py
python3 -B tests/policy_eval.py
bash tests/run.sh
python3 -B tests/package.py
```

Mỗi dòng `intent.tsv` có nhãn, tập huấn luyện, tập xác thực và tập kiểm thử, phân cột bằng tab. Các ví dụ trong từng cột phân cách bằng dấu `|`. Các mẫu do người phát triển soạn, không chứa log người chơi. `test_boundaries.py` kiểm tra các trường hợp trạng thái thay đổi. Các mẫu trong `tests/scenes.jsonl` chỉ dùng để kiểm thử.

## Tài liệu bộ chọn cũ

Phần dưới mô tả nhánh thử nghiệm cũ. Launcher Live 5 không nạp bộ chọn hay các trọng số này.

### Huấn luyện bộ chọn phản ứng

Bộ chọn chạy trước Qwen cho những câu ngắn, riêng lẻ, sau bước xử lý ngữ cảnh và dữ kiện. Nhãn đầu ra gồm 24 nhóm phản ứng và một nhóm còn lại. Ba nhóm mới gồm đánh hụt, tự nhận làm hỏng pha chơi và thoát sát nút. Mỗi nhóm có vài cách trả lời đã kiểm tra. Điểm dưới 0,93 hoặc không đạt kiểm tra ngữ nghĩa sẽ chuyển sang xử lý hội thoại thông thường. Điểm softmax không phải xác suất đã hiệu chuẩn.

## Dữ liệu và cách đo

- Đọc 200.000 tin trong 5.544 phiên từ tệp roblox_chat_sessions.jsonl do người dùng cung cấp. Đây là các phiên tổng hợp có nhiều mẫu trùng nhau.
- Chuẩn hóa chữ, số và một số từ đệm. Giữ tin có 2–15 từ, bỏ tin trùng, dùng quy tắc gắn nhãn sơ bộ và bỏ trường hợp khớp nhiều nhãn. Còn 6.105 câu từ nguồn. Các câu bổ sung và phản ví dụ thủ công làm tăng thêm 563 câu riêng biệt.
- Gom các biến thể gần nhau thành nhóm theo khoảng cách cosine của cụm 3–4 ký tự trong từ, bán kính 0,18. Mỗi nhóm chỉ xuất hiện ở một phía của phép chia. Phép chia theo nhóm văn bản vẫn có thể có những chủ đề hoặc mẫu câu liên quan ở cả hai phía.
- Đầu vào mạng là TF-IDF của từ, cặp từ và bộ ba ký tự. Hai lớp ẩn ReLU gồm 64 và 32 nút. Mạng học 48 vòng trên 5.335 câu, kiểm tra trên 1.333 câu chưa dùng để cập nhật trọng số.
- Macro F1 bằng 0,8004. Trong 1.333 câu kiểm tra có 235 câu thuộc 24 nhóm chuyên biệt. Khi thử từng câu riêng với bộ lọc, mạng chọn phản ứng cho 118 câu và 117 khớp nhãn sơ bộ. Bộ lọc đã được chỉnh sau khi xem các lỗi trên tập kiểm tra, nên kết quả sau lọc chỉ dùng để kiểm tra hồi quy. Câu lệch nhãn là “i am back from afk”. Nhãn ban đầu là nhóm còn lại, mạng xếp vào nhóm quay lại. Các số này dùng để so sánh khả năng nhận diện nhóm. Chúng không đánh giá chất lượng câu chữ, độ chính xác kiến thức hay mức độ giống người. Bài thử trong Try_AI cũng chỉ kiểm tra một số từ khóa.

Các tệp trong thư mục này chỉ dùng khi phát triển. Python 3.12, NumPy, SciPy và scikit-learn 1.8.0 đã được dùng để tạo trọng số. Lệnh dưới đây đọc dữ liệu JSONL trong ZIP và không chạy mã bên trong ZIP.

```sh
python3 -B training/train.py /path/to/roblox_chat_200k_pack.zip
python3 -B training/train.py /path/to/roblox_chat_200k_pack.zip --check
bash tests/run.sh
python3 -B tests/package.py
```

Đặt luau và luau-compile trên PATH cho hai lệnh cuối. Trọng số trong response_weights.json.gz chỉ dành cho bộ chọn. Qwen chạy qua Ollama với trọng số sẵn có, không cần cài thư viện huấn luyện trên máy chơi game. Không dùng lịch sử trò chuyện trực tiếp để huấn luyện.
