-- ============================================================================
-- Cài đặt Shared Progress
-- Chỉnh sửa các giá trị rồi lưu. Mod sẽ đọc lại tệp này khi trò chơi đang chạy
-- và áp dụng thay đổi ở lượt xử lý tiếp theo; không cần khởi động lại, và việc
-- bạn chỉnh sửa bằng trình soạn thảo văn bản hay từ màn hình cài đặt trong trò
-- chơi đều không tạo khác biệt. Giá trị sai không làm hỏng mod: mod ghi một
-- dòng nêu tên lỗi và tiếp tục dùng giá trị mặc định cho mục đó. Nếu không phân
-- tích được tệp (tệp mới lưu được một phần, thiếu dấu phẩy), các cài đặt đang
-- có hiệu lực vẫn giữ nguyên chính xác như trước. Bản cập nhật mod cài lại tệp
-- này với các giá trị mặc định; hãy áp dụng lại phần chỉnh sửa sau đó. Khi tệp
-- này vẫn hoàn toàn giống như lúc được cài đặt, mod sẽ thay tệp bằng bản sao
-- theo ngôn ngữ trò chơi của bạn đúng một lần, khi lần đầu tải một thế giới;
-- sau khi bạn chỉnh sửa, mod sẽ không bao giờ động đến tệp này nữa.
--
-- Nếu bạn cũng chạy mod Universal Config Manager, bạn có thể thay đổi mọi cài
-- đặt trong tệp này ngay trong trò chơi, tại Tùy chọn, Mod Configs. Shared
-- Progress không cần mod đó và sẽ không bao giờ cần: tệp này là nguồn dữ liệu
-- chuẩn.
--
-- ---------------------------------------------------------------------------
-- MOD CHẠY Ở ĐÂU VÀ CÓ THỂ HOẶC KHÔNG THỂ HOÀN TÁC ĐIỀU GÌ
-- ---------------------------------------------------------------------------
-- Shared Progress chỉ chạy ở nơi có quyền điều khiển thế giới: trò chơi của
-- chính bạn khi chơi đơn, trò chơi của host khi chơi phối hợp, hoặc máy chủ
-- chuyên dụng. Ở phía máy khách, mod hoàn toàn không làm gì và tệp này không
-- được đọc; vì vậy bản sao tệp của host hoặc máy chủ quyết định cho tất cả mọi
-- người.
--
-- Mọi việc mod này có thể làm đều chỉ theo một chiều. Palworld không cung cấp
-- cách để mod gỡ công nghệ đã mở khóa hoặc trừ kinh nghiệm, nên thành viên nhận
-- được thứ nào sẽ giữ thứ đó: rời bang hội cũng không lấy lại, và tắt cài đặt
-- cũng vậy. Vì thế dryRun khởi đầu ở trạng thái on. Hãy để on trong một phiên
-- chơi, đọc các dòng [SharedProgress] trong UE4SS.log, rồi mới quyết định.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Nội dung được chia sẻ
    -- ------------------------------------------------------------------------

    -- Các công nghệ bang hội đã mở khóa được gộp lại và cung cấp cho mọi thành
    -- viên. Trò chơi tự quyết định thành viên có được phép có từng công nghệ
    -- hay không, đúng như trên màn hình công nghệ: cấp độ, công nghệ tiên
    -- quyết, trùm tháp và nghiên cứu phòng thí nghiệm bang hội vẫn được áp
    -- dụng, cũng như chi phí điểm. Thành viên chưa đủ điều kiện sẽ tiếp tục chờ
    -- công nghệ đó ở lượt xử lý sau.
    -- Tùy chọn: on, off
    shareTechnology = "on",  -- Chia sẻ tập hợp các công nghệ đã mở khóa trong toàn bang hội; không ai mất công nghệ nào.

    -- Palworld không lưu cấp độ mà tính cấp độ từ kinh nghiệm. Vì vậy, “chia sẻ
    -- cấp độ” chỉ có thể là cấp một lần lượng kinh nghiệm còn thiếu cho thành
    -- viên để đạt cấp cao nhất của bang hội, và không thể hạ cấp của bất kỳ ai.
    -- Tùy chọn: catch_up, off
    shareLevel = "catch_up",  -- Đưa thành viên dưới cấp cao nhất của bang hội lên cấp đó; off giữ nguyên cấp độ của từng thành viên.

    -- mirror: bất cứ thứ gì một thành viên kiếm được, mọi thành viên khác cũng
    --   nhận được, nên tổng kinh nghiệm của bang hội tăng gấp bội theo số thành
    --   viên.
    -- split: mọi thứ kiếm được trong khoảng thời gian đó được gom lại và chia
    --   đều, nên tổng kinh nghiệm của bang hội không đổi và người chơi nhanh
    --   giúp người chơi chậm.
    -- Ở cả hai chế độ, không ai nhận lại phần kinh nghiệm chính mình kiếm được.
    -- Tùy chọn: mirror, split, off
    shareExperience = "mirror",  -- Cách kinh nghiệm kiếm được đến với các thành viên khác: mirror cho mọi người lượng mà bất kỳ thành viên nào kiếm được, split gom lại rồi chia đều, off không chia sẻ gì.

    -- ------------------------------------------------------------------------
    -- Số lượng và tốc độ
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Tỷ lệ phần trăm kinh nghiệm chia sẻ thực sự được cấp; 50 là một nửa, 0 tương đương off.

    levelCatchUpCeiling = 0,  -- Cấp cao nhất mà việc bắt kịp có thể nâng bất kỳ ai lên; 0 theo cấp cao nhất của bang hội, còn 100 là mức tối đa của trò chơi trong cả hai trường hợp.

    maxExpPerPass = 0,  -- Lượng kinh nghiệm lớn nhất một thành viên có thể nhận trong một lượt xử lý; 0 bỏ giới hạn và cho phép bắt kịp cấp ngay lập tức.

    syncIntervalSeconds = 5,  -- Số giây giữa các lượt xử lý; khoảng cách dài hơn giúp máy chủ bận hoạt động nhẹ nhàng hơn nhưng khiến thành viên mới bắt kịp chậm hơn.

    minimumGuildSize = 2,  -- Số thành viên tối thiểu bang hội cần có trước khi chia sẻ bất cứ thứ gì; 2 giúp người chơi đơn lẻ không bị ảnh hưởng.

    -- ------------------------------------------------------------------------
    -- An toàn và chẩn đoán
    -- ------------------------------------------------------------------------

    -- Khi ở trạng thái on, mod làm mọi thứ trừ việc ghi dữ liệu: đọc bang hội,
    -- tính chính xác những gì sẽ cấp cho từng thành viên, rồi in kế hoạch đó
    -- vào UE4SS.log. Không có gì được ghi vào dữ liệu lưu của bất kỳ ai. Hãy
    -- đọc vài lượt xử lý trước khi tắt, vì không thể thu hồi bất cứ thứ gì mod
    -- này ghi.
    -- Tùy chọn: on, off
    dryRun = "on",  -- Ghi nhật ký mọi thay đổi mod sẽ thực hiện mà không thực sự thực hiện; on là cách an toàn để xem mod sẽ làm gì với dữ liệu lưu của bạn.

    -- Mỗi lần bắt đầu trò chơi, mod hỏi alkeari.com về phiên bản mới nhất đã
    -- phát hành và chỉ thông báo trong nhật ký trên màn hình của trò chơi khi
    -- có phiên bản mới hơn. Không có gì được gửi ngoài chính yêu cầu đó. Tắt
    -- giữa phiên chơi sẽ tắt tiếng thông báo đang chờ; bật lên có hiệu lực vào
    -- lần bắt đầu trò chơi tiếp theo.
    checkForUpdates = true,  -- Cho biết mod có thông báo cho bạn khi phiên bản mới hơn của mod được phát hành hay không.

    -- Tùy chọn: quiet, normal, verbose
    logging = "normal",  -- Mức độ ghi vào nhật ký UE4SS của mod này; quiet vẫn giữ dòng tải mod, cảnh báo và sự cố.
}
