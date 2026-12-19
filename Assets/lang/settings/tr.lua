-- ============================================================================
-- Shared Progress ayarları
-- Değerleri düzenleyip kaydedin. Mod, oyun çalışırken bu dosyayı yeniden okur
-- ve değişikliği sonraki geçişte uygular; oyunu yeniden başlatmanız gerekmez ve
-- dosyayı bir metin düzenleyicide ya da oyun içi ayarlar ekranında düzenlemeniz
-- fark etmez. Hatalı bir değer modu bozmaz: hata adını belirten tek bir satır
-- kaydeder ve o giriş için varsayılanı kullanmaya devam eder. Dosya
-- ayrıştırılamazsa (dosya yarım kaydedilmişse, virgül eksikse) yürürlükteki
-- ayarlar aynen korunur. Mod güncellemesi bu dosyayı varsayılanlarla yeniden
-- yükler; ardından düzenlemelerinizi tekrar uygulayın. Bu dosya dağıtıldığı
-- hâliyle tamamen aynı kaldığı sürece mod, dünyayı ilk yüklediğinde onu oyun
-- dilinizdeki kopyayla bir kez değiştirir; dosyayı düzenledikten sonra ona bir
-- daha dokunmaz.
--
-- Universal Config Manager modunu da çalıştırıyorsanız bu dosyadaki her ayarı
-- oyun içinden, Seçenekler, Mod Configs bölümünde değiştirebilirsiniz. Shared
-- Progress buna ihtiyaç duymaz ve hiçbir zaman duymayacaktır: asıl kaynak bu
-- dosyadır.
--
-- ---------------------------------------------------------------------------
-- MODUN ÇALIŞTIĞI YER VE GERİ ALABİLECEĞİ YA DA ALAMAYACAĞI ŞEYLER
-- ---------------------------------------------------------------------------
-- Shared Progress yalnızca dünyanın yetkisinin bulunduğu yerde çalışır: tek
-- oyunculu modda kendi oyununuzda, eşli oyunda hostun oyununda veya özel
-- sunucuda. İstemcide hiçbir şey yapmaz ve bu dosyayı okumaz; dolayısıyla
-- herkes için hostun ya da sunucunun bu dosyadaki kopyası belirleyicidir.
--
-- Bu modun yaptığı her şey tek yönlüdür. Palworld, bir moda açılmış teknolojiyi
-- kaldırma veya deneyim çıkarma yolu sunmaz; bu nedenle bunlardan birini alan
-- üye onu elinde tutar: loncadan ayrılmak da ayarı kapatmak da hiçbir şeyi geri
-- almaz. dryRun bu yüzden on olarak başlar. Bir oturum boyunca on bırakın,
-- UE4SS.log içindeki [SharedProgress] satırlarını okuyun ve ancak ondan sonra
-- karar verin.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Paylaşılanlar
    -- ------------------------------------------------------------------------

    -- Loncanın açtığı teknolojiler bir havuzda toplanır ve her üyeye sunulur.
    -- Her üyeye izin verilip verilmeyeceğine, teknoloji ekranında olduğu gibi
    -- oyunun kendisi karar verir: seviye, ön koşul teknolojisi, kule patronu ve
    -- lonca laboratuvarı araştırması geçerliliğini korur; puan maliyeti de
    -- öyledir. Henüz koşulları karşılamayan üye, o teknolojiyi sonraki geçişte
    -- değerlendirilmek üzere beklemede tutar.
    -- Seçenekler: on, off
    shareTechnology = "on",  -- Açılmış teknolojileri birleşim olarak lonca genelinde paylaşın; hiç kimse bir teknolojiyi kaybetmez.

    -- Palworld seviyeyi saklamaz; deneyimden hesaplar. Bu yüzden “seviye
    -- paylaşımı” yalnızca bir üyeye loncanın en yüksek seviyesine ulaşması için
    -- eksik deneyimi bir kez vermek anlamına gelebilir ve hiç kimsenin
    -- seviyesini düşüremez.
    -- Seçenekler: catch_up, off
    shareLevel = "catch_up",  -- Loncanın en yüksek seviyesinin altındaki üyeleri bu seviyeye çıkarır; off her üyenin seviyesini olduğu gibi bırakır.

    -- mirror: herhangi bir üyenin kazandığını diğer her üye de alır; böylece
    --   loncanın toplam deneyimi üye sayısıyla çarpılır.
    -- split: aralık boyunca kazanılan her şey havuzda toplanıp eşit bölünür;
    --   böylece loncanın toplam deneyimi değişmez ve hızlı oyuncu yavaşa destek
    --   olur.
    -- Her iki modda da hiç kimse kendi kazandığı deneyimi geri almaz.
    -- Seçenekler: mirror, split, off
    shareExperience = "mirror",  -- Kazanılan deneyimin diğer üyelere ulaşma biçimi: mirror herhangi bir üyenin kazandığını herkese verir, split havuzda toplar ve eşit böler, off hiçbir şey paylaşmaz.

    -- ------------------------------------------------------------------------
    -- Miktar ve hız
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Gerçekte verilen paylaşılan deneyimin yüzdesi; 50 yarısıdır, 0 ise off ile aynıdır.

    levelCatchUpCeiling = 0,  -- Seviye telafisinin herhangi bir üyeyi çıkarabileceği en yüksek seviye; 0 loncanın en yüksek seviyesini izler, 100 ise her iki durumda da oyunun azami seviyesidir.

    maxExpPerPass = 0,  -- Bir üyenin tek geçişte alabileceği en yüksek deneyim miktarı; 0 sınırı kaldırır ve seviye telafisinin tek seferde uygulanmasını sağlar.

    syncIntervalSeconds = 5,  -- Geçişler arasındaki saniye sayısı; aralığın uzun olması yoğun sunucuda daha az yük oluşturur, ancak yeni üyelerin yetişmesini yavaşlatır.

    minimumGuildSize = 2,  -- Herhangi bir şey paylaşılmadan önce loncada bulunması gereken üye sayısı; 2, tek başına oynayanı etkilemez.

    -- ------------------------------------------------------------------------
    -- Güvenlik ve tanılama
    -- ------------------------------------------------------------------------

    -- on durumunda mod yazma dışında her şeyi yapar: loncayı okur, her üyeye
    -- tam olarak ne vereceğini hesaplar ve planı UE4SS.log dosyasına yazar.
    -- Kimsenin kayıtlı oyununa hiçbir şey işlenmez. Kapatmadan önce birkaç
    -- geçişi okuyun; çünkü bu modun yazdığı hiçbir şey geri alınamaz.
    -- Seçenekler: on, off
    dryRun = "on",  -- Modun yapacağı her değişikliği uygulamadan kaydeder; on, modun kayıtlı oyununuzda ne yapacağını görmenin güvenli yoludur.

    -- Her oyun başlangıcında mod, yayımlanmış en yeni sürümünü öğrenmek için
    -- alkeari.com adresine istek gönderir ve yalnızca daha yeni bir sürüm varsa
    -- oyunun ekran günlüğünde bildirir. İsteğin kendisi dışında hiçbir şey
    -- gönderilmez. Oturum ortasında kapatmak bekleyen bildirimi susturur; açmak
    -- ise oyunun bir sonraki başlangıcında etkili olur.
    checkForUpdates = true,  -- Modun daha yeni bir sürümü yayımlandığında size bildirip bildirmeyeceğini belirler.

    -- Seçenekler: quiet, normal, verbose
    logging = "normal",  -- Bu modun UE4SS günlüğüne ne kadar yazacağı; quiet yükleme satırını, uyarıları ve sorunları göstermeye devam eder.
}
