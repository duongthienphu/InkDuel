INK DUEL 0.8.1   /   Võ đường ba hệ

CHẠY GAME
Windows x64 – Giải nén vào thư mục có quyền ghi. Chạy InkDuel.exe cùng thư mục với InkDuel.pck.
Mã nguồn – Import project.godot trong Godot 4.4.1 hoặc 4.8, nhấn F5. Mở dự án v08 riêng để tránh trộn file với v07.
Menu có Thiết kế nhân vật, Luyện tập, Đấu bot và Huấn luyện AI. Trong Đấu bot bấm nút Đối thủ để đổi hệ, kể cả cùng hệ.
Phụ kiện chỉ thay đổi hình vẽ. Hồ sơ lưu trong user://duelist.cfg. Bảng Q của hai bot lưu ở dojo.cfg cạnh project.godot hoặc cạnh InkDuel.exe sau mỗi trận tự đấu. Bản 0.8 dùng bảng mới vì số chiêu và trạng thái đã đổi. Nếu có dojo.cfg bản 0.7 ngay trong thư mục chạy, game sao lưu thành dojo.cfg.v7-*.bak trước khi tạo bảng mới.

ĐIỀU KHIỂN
WASD di chuyển, Space nhảy. Giữ chuột phải vẽ một nét, thả để nạp. Ô đang chọn đã có chiêu thì tự tìm ô trống kế tiếp. Cuộn hoặc 1–3 chọn ô. Chuột trái dùng chiêu, ô trống đánh thường. G mở sổ tay. T đổi bài tập. P tạm dừng đấu. R đặt lại. Esc đóng bảng hoặc về menu.
Ký hiệu      —    V, ^     O     S     Z
Mực          15    25    30    25    40
Giây vẽ      0,2   0,3   0,4   0,5   0,7
Bot cần thêm 0,1 giây. Mực hồi 9 mỗi giây, tối đa 100. Đòn thường và đòn ngang gây sát thương ở gần ngắt Z. Liên hoàn trảm còn ngắt nét khác. Tường mực là vật cản, không có sát thương khi đặt.

CHỈ SỐ VÀ TƯƠNG TÁC
Cung Thủ 450 HP, 310 px/s, giáp 9%, giữ 5 giây. Tên thường 16, bắn lùi 18, mưa tên 4 × 9. Bẫy tồn tại 6 giây, trói 1,2 giây. Dây neo kéo bản thân về địch, mép sân hoặc điểm neo trên cao, làm sập tường mực. Z ngắm 0,3 giây, sát thương 58 xuyên tường và phản đòn.
Kiếm Sư 500 HP, 280 px/s, giáp 18%, giữ 8 giây. Chém thường 16. Kiếm khí 24 xuyên bóng, phá bẫy và tường. Lướt 0,25 giây gây 32, né tên thường và mưa tên. Phản đòn 0,7 giây. Gió gây 21, kéo và hất tung, xóa bẫy và hố phía trước. Z chém 3 × 14 trong tầm 380 px.
Họa Sư 445 HP, 295 px/s, giáp 12%, giữ 6 giây. Đạn mực 610 px/s, tên thường 800 px/s. Đạn mực gây 40 trong 320 px đầu, sau đó 12. Tường tồn tại 4 giây. Bóng đuổi trong 3 giây, nổ làm chậm 35% trong 1,5 giây ở bán kính 115 px và có thể đỡ nguyên combo Z nếu ở gần chủ. Hố hút 2,5 giây, bẻ đường đạn. S sao chép một kỹ năng đang hoạt động khi sóng chạm chiêu, không chép đòn thường. Nếu đầy ô sẽ thay ô sắp hết hạn. Z khóa vị trí chân địch lúc tung, nổ sau 0,6 giây trong 142 px, gây 45. Có thể chạy ra khỏi vùng nổ.
Các số sát thương trên tính trước giáp. Sau 60 giây bên còn nhiều HP tuyệt đối hơn thắng, bằng nhau thì hòa.

HUẤN LUYỆN AI VÀ ĐO TỶ LỆ
Hai bot học Q-learning dạng bảng. Chu kỳ 9 trận gồm 3 trận cùng hệ và 6 trận đổi bên. Bảng Q chọn hành động cùng với chiến thuật có sẵn. Mỗi quyết định có 22% khám phá ngẫu nhiên. Khi điểm đã học khác điểm ban đầu, trong số quyết định còn lại 20% dùng lựa chọn Q và 80% dùng chiến thuật ban đầu để hạn chế lặp một hành động. Di chuyển và ngắm dùng luật. Bot mới cũng có chiến thuật ban đầu.
Mở Huấn luyện AI → Đo tỷ lệ. Chọn 20, 60 hoặc 200 trận mỗi cặp. Đo bot mới tạo hai bot với bảng trống ở từng trận. Đo sau X trận dùng bản sao bảng Q đã lưu ở cuối trận X và khóa cập nhật trong khi đo. Bấm Tự đo để chọn 9, 45, 90 hoặc tắt. Nút −/+ chỉnh chu kỳ từng trận. Bấm Trở lại để chạy tiếp. Tới bội số của chu kỳ game tự dừng để đo.
Mỗi hệ tham gia 400 trên 600 trận khi chọn 200 trận/cặp. Mục tiêu 33,33% là số thắng chia cho 600. Tỷ lệ thắng riêng trong 400 trận có mặt hướng tới 50%. Trận cùng hệ chỉ dùng khi học.

KẾT QUẢ ĐO GODOT 4.4.1
                            Cung Thủ   Kiếm Sư   Họa Sư   Hòa
Bot mới, 600 trận              200       202       197     1
Sau 90 trận học, 600 trận      205       179       215     1
Một lần huấn luyện có 30 trận cùng hệ. Không cộng 90 trận huấn luyện vào mẫu đánh giá. Tỷ lệ có thể thay đổi theo seed và cách học. Đây là phép đo bot đấu bot, chưa có dữ liệu người chơi.

CHẠY LẠI TỪ BẢN MÃ NGUỒN
Nhật ký có tiêu đề trong tests/results/matches.csv. Các lệnh sau chạy từ thư mục dự án, dùng Godot 4.4.1 trên PATH và file đầu ra mới. Tham số đầu -1 để học, 0/1/2 để đo từng cặp. File q.bin dành riêng cho dòng lệnh.
godot --headless --script tests/eval.gd -- 0 200 130000 fresh0.csv
godot --headless --script tests/eval.gd -- 1 200 131000 fresh1.csv
godot --headless --script tests/eval.gd -- 2 200 132000 fresh2.csv
godot --headless --script tests/eval.gd -- -1 90 140000 train.csv q.bin
godot --headless --script tests/eval.gd -- 0 200 141000 after0.csv q.bin
godot --headless --script tests/eval.gd -- 1 200 142000 after1.csv q.bin
godot --headless --script tests/eval.gd -- 2 200 143000 after2.csv q.bin
Cột CSV dòng lệnh lần lượt là seed, hệ trái, hệ phải, hệ thắng, giây, HP trái, HP phải. Mã 0 Cung Thủ, 1 Kiếm Sư, 2 Họa Sư, -1 hòa.
Kiểm tra tích hợp bằng godot --script tests/test.gd

BẢN 0.8.1 – TỐC HỌA
V và ^ cùng nạp chiêu thứ hai. S chấp nhận vòng cong trên ngắn, Z chấp nhận đuôi kéo dài hoặc hơi chếch lên. Vẽ liền một nét theo chiều thuận hoặc ngược. Nếu S bị bỏ sót, rê nhẹ sang phải ở giữa trước khi kéo đuôi sang trái. Game ghi sự kiện chuột giữa các khung hình. Không thay đổi thông số chiến đấu hoặc dữ liệu học v0.8.
Để cập nhật dự án v0.8 chưa chỉnh sửa, chép rules.gd và main.gd mới vào thư mục dự án cũ. Nếu dùng bản Windows v0.8, chỉ cần thay InkDuel.pck khi đã tắt game. Giữ nguyên dojo.cfg.
