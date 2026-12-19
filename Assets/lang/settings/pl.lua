-- ============================================================================
-- Ustawienia Shared Progress
-- Zmień wartości i zapisz plik. Mod odczytuje go ponownie podczas działania gry
-- i stosuje zmianę w następnym przebiegu; restart nie jest potrzebny, a sposób
-- edycji nie ma znaczenia – możesz użyć edytora tekstu albo ekranu ustawień w
-- grze. Nieprawidłowa wartość nigdy nie psuje działania moda: mod zapisuje
-- jeden wiersz z nazwą błędu i zachowuje wartość domyślną dla tego wpisu; jeśli
-- pliku nie da się sparsować (został zapisany tylko częściowo albo brakuje
-- przecinka), obowiązujące ustawienia pozostają dokładnie takie jak wcześniej.
-- Aktualizacja moda ponownie instaluje ten plik z wartościami domyślnymi; po
-- aktualizacji wprowadź swoje zmiany ponownie. Dopóki plik jest dokładnie taki
-- jak po instalacji, mod raz zastępuje go kopią w języku gry przy pierwszym
-- wczytaniu świata; po edycji plik nie jest już zmieniany.
--
-- Jeśli używasz również moda Universal Config Manager, każde ustawienie z tego
-- pliku możesz zmienić w grze, w menu Opcje, Mod Configs. Shared Progress go
-- nie potrzebuje i nigdy nie będzie potrzebować: ten plik jest źródłem prawdy.
--
-- ---------------------------------------------------------------------------
-- GDZIE MOD DZIAŁA I CZEGO MOŻE, A CZEGO NIE MOŻE COFNĄĆ
-- ---------------------------------------------------------------------------
-- Shared Progress działa tylko tam, gdzie znajduje się władza nad światem: w
-- twojej grze w trybie jednoosobowym, w grze hosta w trybie co-op albo na
-- serwerze dedykowanym. Na kliencie nie robi absolutnie nic i nie odczytuje
-- tego pliku, więc kopia hosta lub serwera decyduje za wszystkich.
--
-- Wszystkie działania tego moda są nieodwracalne. Palworld nie daje modom
-- sposobu na usunięcie odblokowanej technologii ani odjęcie doświadczenia, więc
-- członek, który otrzyma jedno z nich, już je zachowuje: opuszczenie gildii
-- niczego nie odbiera, podobnie jak wyłączenie ustawienia. Dlatego dryRun
-- zaczyna od on. Pozostaw je włączone przez jedną sesję, przeczytaj wiersze
-- [SharedProgress] w UE4SS.log i dopiero wtedy zdecyduj.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Co jest współdzielone
    -- ------------------------------------------------------------------------

    -- Odblokowane technologie gildii są łączone i udostępniane każdemu
    -- członkowi. O tym, czy członek może mieć daną technologię, decyduje sama
    -- gra, dokładnie tak jak na ekranie technologii: nadal obowiązują poziom,
    -- technologia będąca wymaganiem wstępnym, boss wieży i badania w
    -- laboratorium gildii, a także koszt punktowy. Technologia, której członek
    -- nie może jeszcze zdobyć, pozostaje w oczekiwaniu na kolejny przebieg.
    -- Opcje: on, off
    shareTechnology = "on",  -- Udostępnia członkom gildii sumę ich odblokowanych technologii; nikt nigdy nie traci żadnej z nich.

    -- Poziom nie jest przechowywany w Palworld: wynika z doświadczenia. Dlatego
    -- „współdzielenie poziomu” może oznaczać tylko jednorazowe przyznanie
    -- członkowi brakującego doświadczenia, aby osiągnął najwyższy poziom
    -- gildii. Nie może obniżyć poziomu żadnego gracza.
    -- Opcje: catch_up, off
    shareLevel = "catch_up",  -- Podnosi członków poniżej najwyższego poziomu gildii do tego poziomu; off pozostawia poziom każdego członka bez zmian.

    -- mirror: to, co zdobywa dowolny członek, otrzymują również wszyscy
    --   pozostali, więc całkowite doświadczenie gildii mnoży się przez liczbę
    --   członków.
    -- split: całe doświadczenie zdobyte w danym przedziale trafia do wspólnej
    --   puli i jest dzielone po równo, więc łączna ilość doświadczenia gildii
    --   się nie zmienia, a szybszy gracz wspiera wolniejszego.
    -- W żadnym trybie nikt nie otrzymuje ponownie własnego zdobytego
    -- doświadczenia.
    -- Opcje: mirror, split, off
    shareExperience = "mirror",  -- Jak zdobyte doświadczenie trafia do pozostałych członków: mirror daje wszystkim to, co zdobył dowolny członek, split gromadzi je i dzieli po równo, a off niczego nie udostępnia.

    -- ------------------------------------------------------------------------
    -- Ile i jak szybko
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Procent współdzielonego doświadczenia, który faktycznie zostaje przyznany; 50 zmniejsza go o połowę, a 0 oznacza to samo co off.

    levelCatchUpCeiling = 0,  -- Najwyższy poziom, do którego mechanizm nadrabiania może podnieść dowolnego gracza; 0 oznacza najwyższy poziom gildii, a 100 jest w każdym przypadku maksymalnym poziomem w grze.

    maxExpPerPass = 0,  -- Największa ilość doświadczenia, jaką jeden członek może otrzymać w jednym przebiegu; 0 usuwa limit i pozwala nadrobić braki od razu.

    syncIntervalSeconds = 5,  -- Liczba sekund między przebiegami; dłuższy odstęp mniej obciąża zajęty serwer i wolniej nadrabia zaległości nowego członka.

    minimumGuildSize = 2,  -- Liczba członków wymagana, aby gildia cokolwiek udostępniała; wartość 2 pozostawia samotnego gracza bez zmian.

    -- ------------------------------------------------------------------------
    -- Bezpieczeństwo i diagnostyka
    -- ------------------------------------------------------------------------

    -- Przy on mod robi wszystko oprócz zapisywania: odczytuje gildię, dokładnie
    -- oblicza, co przyznałby każdemu członkowi, i wypisuje plan do UE4SS.log.
    -- Nic nie trafia do żadnego zapisu gry. Przed wyłączeniem przeczytaj kilka
    -- przebiegów, ponieważ niczego, co zapisze ten mod, nie da się cofnąć.
    -- Opcje: on, off
    dryRun = "on",  -- Zapisuje każdą zmianę, którą mod by wprowadził, ale jej nie wprowadza; on to bezpieczny sposób, aby zobaczyć, co mod zrobiłby z twoim zapisem gry.

    -- Raz przy każdym uruchomieniu gry mod pyta alkeari.com o najnowszą
    -- opublikowaną wersję i informuje o niej w widocznym w grze logu tylko
    -- wtedy, gdy istnieje nowsza wersja. Poza samym zapytaniem nic nie jest
    -- wysyłane. Wyłączenie tej opcji w trakcie sesji wycisza oczekujące
    -- powiadomienie; włączenie zaczyna działać przy następnym uruchomieniu gry.
    checkForUpdates = true,  -- Określa, czy mod informuje cię o opublikowaniu jego nowszej wersji.

    -- Opcje: quiet, normal, verbose
    logging = "normal",  -- Jak dużo ten mod zapisuje w logu UE4SS; quiet pozostawia wiersz ładowania, ostrzeżenia i problemy.
}
