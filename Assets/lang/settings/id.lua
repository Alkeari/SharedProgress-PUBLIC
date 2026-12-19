-- ============================================================================
-- Pengaturan Shared Progress
-- Ubah nilai lalu simpan. Mod membaca ulang file ini saat game berjalan dan
-- menerapkan perubahan pada putaran berikutnya; Anda tidak perlu memulai ulang,
-- dan tidak ada bedanya apakah Anda mengedit file dengan editor teks atau
-- melalui layar pengaturan dalam game. Nilai yang salah tidak akan merusak mod:
-- mod mencatat satu baris yang menyebutkan kesalahan dan tetap menggunakan
-- nilai default untuk entri tersebut. Jika file tidak dapat diuraikan (file
-- tersimpan sebagian, koma hilang), semua pengaturan yang sedang berlaku tetap
-- persis seperti sebelumnya. Pembaruan mod memasang ulang file ini dengan nilai
-- default; terapkan kembali perubahan Anda setelahnya. Selama file ini masih
-- sama persis seperti saat dipasang, mod akan sekali menggantinya dengan
-- salinan dalam bahasa game Anda, saat pertama kali memuat dunia; setelah Anda
-- mengeditnya, file ini tidak akan pernah disentuh.
--
-- Jika Anda juga menjalankan mod Universal Config Manager, setiap pengaturan
-- dalam file ini dapat diubah dari dalam game, di Opsi, Mod Configs. Shared
-- Progress tidak memerlukannya dan tidak akan pernah memerlukannya: file ini
-- adalah sumber kebenaran.
--
-- ---------------------------------------------------------------------------
-- TEMPAT MOD INI BERJALAN, SERTA HAL YANG BISA DAN TIDAK BISA DIBATALKANNYA
-- ---------------------------------------------------------------------------
-- Shared Progress hanya berjalan di tempat otoritas dunia berada: game Anda
-- sendiri dalam mode pemain tunggal, game host dalam permainan kooperatif, atau
-- server khusus. Di klien, mod sama sekali tidak melakukan apa pun dan file ini
-- tidak dibaca, jadi salinan file ini milik host atau server yang menentukan
-- untuk semua orang.
--
-- Semua yang dilakukan mod ini bersifat satu arah. Palworld tidak menyediakan
-- cara bagi mod untuk menghapus teknologi yang sudah terbuka atau mengurangi
-- pengalaman, jadi anggota yang menerima salah satunya akan tetap memilikinya:
-- keluar dari guild tidak mengambilnya kembali, begitu pula mematikan
-- pengaturan. Karena itulah dryRun dimulai dalam keadaan on. Biarkan tetap on
-- selama satu sesi, baca baris [SharedProgress] di UE4SS.log, baru kemudian
-- putuskan.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Yang dibagikan
    -- ------------------------------------------------------------------------

    -- Teknologi yang telah dibuka oleh guild dikumpulkan lalu ditawarkan kepada
    -- setiap anggota. Game sendiri yang menentukan apakah seorang anggota boleh
    -- memilikinya, persis seperti di layar teknologi: level, teknologi
    -- prasyarat, bos menara, dan riset lab guild tetap berlaku, begitu juga
    -- biaya poin. Anggota yang belum memenuhi syarat akan tetap menunggu
    -- teknologi tersebut pada putaran berikutnya.
    -- Opsi: on, off
    shareTechnology = "on",  -- Bagikan teknologi yang telah dibuka ke seluruh guild sebagai gabungan; tidak ada yang akan kehilangan teknologi.

    -- Level tidak disimpan di Palworld: level dihitung dari pengalaman. Jadi,
    -- “berbagi level” hanya dapat berarti sekali memberikan pengalaman yang
    -- masih kurang kepada anggota agar mencapai level tertinggi dalam guild,
    -- dan tidak pernah dapat menurunkan level siapa pun.
    -- Opsi: catch_up, off
    shareLevel = "catch_up",  -- Naikkan anggota yang levelnya di bawah level tertinggi guild hingga level tersebut; off membiarkan level setiap anggota tetap seperti semula.

    -- mirror: apa pun yang diperoleh seorang anggota juga diterima oleh semua
    --   anggota lainnya, sehingga total pengalaman guild berlipat sesuai jumlah
    --   anggota.
    -- split: semua yang diperoleh selama selang waktu tersebut dikumpulkan lalu
    --   dibagi rata, sehingga total pengalaman guild tetap sama dan pemain yang
    --   cepat membantu pemain yang lambat.
    -- Dalam kedua mode, tidak ada yang menerima kembali pengalaman yang
    -- diperolehnya sendiri.
    -- Opsi: mirror, split, off
    shareExperience = "mirror",  -- Cara pengalaman yang diperoleh diberikan kepada anggota lain: mirror memberi semua orang sebanyak yang diperoleh anggota mana pun, split mengumpulkannya lalu membaginya rata, off tidak membagikan apa pun.

    -- ------------------------------------------------------------------------
    -- Jumlah dan kecepatan
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Persentase pengalaman bersama yang benar-benar diberikan; 50 berarti setengahnya, 0 sama dengan off.

    levelCatchUpCeiling = 0,  -- Level tertinggi yang dapat dicapai siapa pun melalui penyelarasan level; 0 mengikuti level tertinggi guild, sedangkan 100 adalah batas maksimum game dalam kedua keadaan.

    maxExpPerPass = 0,  -- Jumlah pengalaman terbesar yang boleh diterima seorang anggota dalam satu putaran; 0 menghapus batas dan memungkinkan penyelarasan level diterapkan sekaligus.

    syncIntervalSeconds = 5,  -- Jeda dalam detik antarputaran; jeda yang lebih panjang mengurangi beban server yang sibuk dan memperlambat penyelarasan anggota baru.

    minimumGuildSize = 2,  -- Jumlah minimum anggota dalam guild sebelum apa pun dibagikan; 2 membuat pemain solo tidak terpengaruh.

    -- ------------------------------------------------------------------------
    -- Keamanan dan diagnostik
    -- ------------------------------------------------------------------------

    -- Dalam keadaan on, mod melakukan semuanya kecuali menulis: mod membaca
    -- guild, menghitung dengan tepat apa yang akan diberikan kepada setiap
    -- anggota, lalu mencetak rencana itu ke UE4SS.log. Tidak ada yang masuk ke
    -- penyimpanan siapa pun. Baca beberapa putaran sebelum mematikannya, karena
    -- apa pun yang ditulis mod ini tidak dapat ditarik kembali.
    -- Opsi: on, off
    dryRun = "on",  -- Catat setiap perubahan yang akan dilakukan mod tanpa benar-benar melakukannya; on adalah cara aman untuk melihat dampaknya terhadap penyimpanan Anda.

    -- Sekali setiap kali game dimulai, mod meminta alkeari.com untuk versi
    -- terbitan terbarunya dan hanya memberi tahu Anda di log layar game jika
    -- ada versi yang lebih baru. Tidak ada yang dikirim selain permintaan itu
    -- sendiri. Mematikannya di tengah sesi membungkam pemberitahuan yang masih
    -- menunggu; menyalakannya berlaku saat game dimulai berikutnya.
    checkForUpdates = true,  -- Menentukan apakah mod memberi tahu Anda saat versi yang lebih baru diterbitkan.

    -- Opsi: quiet, normal, verbose
    logging = "normal",  -- Seberapa banyak mod ini menulis ke log UE4SS; quiet tetap menampilkan baris pemuatan, peringatan, dan masalah.
}
