INK DUEL   /   Đấu bot 07 • Vở ô li   /   Godot 4.4.1

Windows x64
Giải nén toàn bộ, giữ InkDuel.exe và InkDuel.pck cùng thư mục. Mở InkDuel.exe.
Bản thử nghiệm chưa ký số. Không cần mạng hay cài Godot để chơi bản Windows.

Mã nguồn
Mở Godot 4.4.1, Import project.godot rồi F6 trong main.tscn hoặc F5.
main.gd điều khiển giao diện, tạo hình, hiệu ứng và sân tập.
rules.gd chứa chỉ số và nhận dạng nét. landscape.gd vẽ cảnh.
Để xuất Windows, cài export templates 4.4.1, chọn Windows Desktop và thư mục xuất.
Kiểm thử tự động trên Linux với thư mục dữ liệu tạm, có màn hình đồ họa
XDG_DATA_HOME=$(mktemp -d) godot --script tests/test.gd

Bắt đầu
Bảng mực có 7 sắc độ từ đen đến trắng. Máu và cảnh báo dùng đỏ, kỹ năng dùng xanh.
Nhập tên tối đa 12 ký tự. Giữ trái vẽ mũ, tóc, kính... Có thể để trống phần vẽ.
Lưu và chọn hệ. Mỗi lần mở game đều vào menu. Chọn Thiết kế nhân vật để sửa.
Một hồ sơ duy nhất được lưu ở %APPDATA%\Godot\app_userdata\Ink Duel\duelist.cfg
Phụ kiện là lớp nét đi theo thân và lật theo hướng nhìn, không gắn riêng từng khớp.
Vùng trúng đòn cố định 38 x 94. Chưa có tài khoản online, PvP qua mạng hay đánh ải.

Sân tập
WASD di chuyển, Space nhảy, G đọc sổ tay và tạm dừng. Esc hủy nét hoặc về menu.
Giữ chuột phải vẽ một nét và thả. Vẽ ngang —, V (Cung thủ) hoặc ^ (Kiếm sư),
vòng O và Z. Kiếm sư cũng có thể vẽ ↑ từ thân lên đỉnh rồi vẽ hai cánh.
Nét vẽ nhanh hơn mức tối thiểu sẽ chờ đủ giờ mới vào ô. Thử nét dài 80–150 px.
Từ ô đang chọn, game tìm ô trống theo vòng 1 → 2 → 3 → 1, giữ nguyên ô sử dụng.
Ô đầy, thiếu mực hoặc vẽ sai không mất mực. Mỗi ô hết hạn độc lập và không hoàn mực.
Cuộn chuột hoặc nhấn 1–3 để đổi ô. Nhấp trái để dùng. Ô trống đánh thường.
Chi phí lần lượt 15 / 25 / 30 / 40. Mực tối đa 100, hồi 9/s.
G mở chi tiết chiêu, sát thương và thời gian. T đổi bài tập và đặt lại sân. R tập lại.

Bài tập đề xuất
1. Kiếm sư, nhấn T một lần. Khi tên sắp tới, nhấp trái hướng về tên để phá.
   Thử O để dội tên. Thử ^ để lướt qua tên thường. Đến gần rồi dùng Z vào bia.
2. Nhấn T lần nữa. Phản được tên quạt, nhưng cần né tia đỏ của Z.
   Một nhát chém chỉ phá được tối đa một tên trong chùm.
3. Cung thủ, nhấn T ba lần. Vẽ O đặt giữa hai bên trên sàn và chờ đối thủ lao vào.
   Trói cho phép chém hoặc phản đòn tại chỗ. Dùng — để ngắt lướt khi đối thủ tới gần.
4. Cung thủ, nhấn T bốn lần. So sánh V và Z khi vòng kiếm quanh bia đang xoay.
5. T lần nữa trở về bia tĩnh. Bia 500 HP, 0 giáp, tự dựng lại sau 2 giây.
   Các bài tập dùng hành động theo kịch bản. Bia không tiêu mực và không cần vẽ.

Cân bằng thử nghiệm
Mốc giảm sát thương 10%, tốc chạy 260 px/s.
Cung thủ 450 HP, giáp 8%, 310 px/s, giữ 5 s. Kiếm sư 500 HP, giáp 25%, 286 px/s, giữ 8 s.
Bắn lùi có tầm 510 px. Cung thủ bật lùi 165 px, mục tiêu bị đẩy 145 px nếu không bị trói.
Tầm tên tối đa 998,4 px theo khung 1280 px. Tên thường rơi từ 560 px.
Khi phản đòn, tên bắt đầu một lượt bay mới hướng về người bắn.
Lướt nhắm vào bia sẽ đi qua thêm tối đa 60 px, tổng quãng đường không quá 340 px.
Bẫy tự chiếu xuống vùng sàn. Bật lùi và lướt đều bị chặn tại biên sân.
Luật chiến đấu và bài tập nằm trong arena.gd. Các con số là cấu hình thử của bản 0.7.

Đấu bot và huấn luyện AI
Menu có 4 mục. Có thể vào chơi với tên Khách. G mở sổ tay, P tạm dừng, Esc về menu.
Đấu bot cho chọn class, Bot B dùng class còn lại với bảng học đã lưu. Trận này không cập nhật bảng.
Trong huấn luyện, Bot A và B đổi class mỗi trận. Khi còn 0 HP hoặc sau 60 giây,
bên nhiều HP tuyệt đối hơn thắng. Bằng nhau là hòa. Trận mới tự bắt đầu sau 1,7 giây mô phỏng.
Nhấp tốc độ để chuyển 1×, 2×, 4×, 0,25×, 0,5×. Tốc độ áp dụng cho toàn bộ mô phỏng.
A và B có bảng Q riêng. Thứ tự trận, kết quả, 10 trận gần nhất và bảng học được lưu sau mỗi trận
trong dojo.cfg cạnh project.godot khi chạy từ Godot, hoặc cạnh InkDuel.exe khi chơi bản Windows.
Lần đầu mở, nếu chưa có dojo.cfg tại đây, game sẽ sao chép dữ liệu học từ
%APPDATA%\Godot\app_userdata\Ink Duel\dojo.cfg nếu có, hoặc tạo tệp mới.
Bản cũ vẫn giữ nguyên. Dữ liệu nhân vật vẫn ở AppData. Hai thư mục chạy có dữ liệu riêng.
Đóng game trước khi sao chép dojo.cfg sang thư mục phiên bản khác để tiếp tục học.
Hãy giải nén vào thư mục có quyền ghi. Thoát giữa trận không lưu trận dở.
X và Y là tọa độ chân trên sân. H là độ cao nhảy. Mỗi ô có thời gian giữ còn lại.
Người quan sát xem được cả hai thanh mực. Khi đấu chỉ thấy mực bản thân.
Bot nhận máu, vị trí và thông tin ô, hạn giữ và phản đòn công khai. Không đọc mực hay thao tác chuột đối thủ.
Bot mô phỏng thời gian vẽ, không điều khiển con trỏ. Nét ngang, V hoặc ^, O, Z mất tối thiểu
0,3 / 0,4 / 0,5 / 0,8 giây với bot. Người chơi vẫn cần 0,2 / 0,3 / 0,4 / 0,7 giây.
Bot chờ thêm 0,31 giây trước khi dùng, nghỉ 0,55 giây sau chiêu,
0,62 giây sau đánh thường. Dùng chung chi phí, hồi mực và hạn giữ với người chơi.
Các bài bù nhìn cũ là kịch bản riêng, không dùng bộ điều khiển bot.

brain.gd học chọn giữa chuẩn bị 4 kỹ năng, đánh thường và di chuyển.
Trạng thái gồm class, khoảng cách, mực bản thân, tương quan HP và nguy cơ từ ô đối phương.
Thưởng bằng thay đổi chênh lệch HP chia 40, cộng 2 khi thắng hoặc trừ 2 khi thua.
Điều khiển di chuyển, ngắm, thứ tự dùng chiêu đã nạp và điều kiện ra đòn dùng quy tắc.
Đây là Q-learning dạng bảng, có khám phá ngẫu nhiên. Chưa đánh giá sức mạnh với người chơi thật.

Kiểm tra cân bằng
Mỗi đợt 200 trận, 100 lần Cung thủ bên trái và 100 lần bên phải. Mỗi trận dùng
seed khác và hai bot mới. Bot học trong trận rồi bỏ bảng Q khi trận kết thúc.
Không đọc, ghi hay xóa dojo.cfg. Chế độ Huấn luyện AI trong game vẫn học liên tục.
Chạy lại đợt đầu kiểm định bằng Godot 4.4.1 tại thư mục dự án
godot --headless --script tests/balance.gd -- 100000
Các đợt tiếp theo bắt đầu ở 101000, 102000, 103000, 104000.
Để thử cấu hình khác, sau seed có thể ghi tốc chạy Cung thủ, tốc chạy Kiếm sư,
giáp Cung thủ, giáp Kiếm sư và đường dẫn CSV tùy chọn. Ví dụ cấu hình 0.6
godot --headless --script tests/balance.gd -- 70000 310 286 8 12 old.csv
