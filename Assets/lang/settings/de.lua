-- ============================================================================
-- Shared Progress-Einstellungen
-- Bearbeite die Werte und speichere die Datei. Das Mod liest diese Datei erneut
-- ein, während das Spiel läuft, und übernimmt die Änderung beim nächsten
-- Durchgang; ein Neustart ist nicht nötig. Es macht keinen Unterschied, ob du
-- die Datei in einem Texteditor oder über einen Einstellungsbildschirm im Spiel
-- bearbeitest. Ein ungültiger Wert bringt das Mod nicht zum Absturz: Es
-- protokolliert eine Zeile mit dem Fehler und behält für diesen Eintrag den
-- Standardwert bei. Eine Datei, die sich nicht einlesen lässt (etwa eine halb
-- gespeicherte Datei oder ein fehlendes Komma), lässt die bereits geltenden
-- Einstellungen unverändert. Bei einem Mod-Update wird diese Datei mit den
-- Standardwerten neu installiert; übernimm deine Änderungen danach erneut.
-- Solange diese Datei noch exakt dem Auslieferungszustand entspricht, ersetzt
-- das Mod sie einmalig beim ersten Laden einer Welt durch die Version in der
-- Sprache deines Spiels. Nachdem du sie bearbeitet hast, wird sie nicht mehr
-- angerührt.
--
-- Wenn du außerdem das Mod Universal Config Manager verwendest, kannst du jede
-- Einstellung in dieser Datei im Spiel unter Optionen, Mod Configs ändern.
-- Shared Progress benötigt es nicht und wird es auch nie benötigen: Diese Datei
-- ist maßgeblich.
--
-- ---------------------------------------------------------------------------
-- WO DAS MOD LÄUFT UND WAS ES RÜCKGÄNGIG MACHEN KANN UND WAS NICHT
-- ---------------------------------------------------------------------------
-- Shared Progress läuft nur dort, wo die Autorität der Welt liegt: in deinem
-- eigenen Spiel im Einzelspielermodus, im Spiel des Hosts im Koop oder auf dem
-- dedizierten Server. Auf einem Client tut es überhaupt nichts und liest diese
-- Datei nicht ein. Deshalb entscheidet die Datei des Hosts oder Servers für
-- alle.
--
-- Alles, was dieses Mod tun kann, wirkt nur in eine Richtung. Palworld bietet
-- einem Mod keine Möglichkeit, eine Technologie-Freischaltung zu entfernen oder
-- Erfahrung abzuziehen. Wer eines von beidem erhält, behält es also: Beim
-- Verlassen der Gilde wird nichts zurückgenommen, und auch das Ausschalten
-- einer Einstellung nimmt nichts zurück. Deshalb ist dryRun standardmäßig
-- eingeschaltet. Lass es eine Spielsitzung lang eingeschaltet, lies die Zeilen
-- mit [SharedProgress] in UE4SS.log und entscheide erst danach.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Was geteilt wird
    -- ------------------------------------------------------------------------

    -- Die freigeschalteten Technologien der Gilde werden zusammengeführt und
    -- allen Mitgliedern angeboten. Das Spiel entscheidet selbst, ob ein
    -- Mitglied eine Technologie erhalten darf, genau wie auf dem
    -- Technologie-Bildschirm: Stufe, vorausgesetzte Technologien, Turmboss und
    -- Gildenlabor-Forschung gelten weiterhin, ebenso die Punktekosten. Ein
    -- Mitglied, das die Voraussetzungen noch nicht erfüllt, erhält die
    -- Technologie bei einem späteren Durchgang.
    -- Optionen: on, off
    shareTechnology = "on",  -- Teilt die freigeschalteten Technologien innerhalb der Gilde als gemeinsame Auswahl; niemand verliert jemals eine Technologie.

    -- Die Stufe wird in Palworld nicht gespeichert, sondern anhand der
    -- Erfahrung berechnet. „Stufe teilen“ kann daher nur bedeuten, einem
    -- Mitglied einmalig die Erfahrung zu gewähren, die ihm zur höchsten Stufe
    -- der Gilde fehlt. Die Stufe kann dadurch niemals sinken.
    -- Optionen: catch_up, off
    shareLevel = "catch_up",  -- Bringt Mitglieder unter der höchsten Stufe der Gilde auf diese Stufe; mit off bleibt die Stufe jedes Mitglieds unverändert.

    -- mirror: Was ein Mitglied verdient, erhalten auch alle anderen Mitglieder;
    --   dadurch vervielfacht sich die Gesamterfahrung der Gilde mit der Anzahl
    --   ihrer Mitglieder.
    -- split: Die gesamte im Zeitraum verdiente Erfahrung wird gesammelt und
    --   gleichmäßig aufgeteilt. Die Gesamterfahrung der Gilde bleibt dadurch
    --   unverändert, und schnelle Spieler gleichen langsame aus.
    -- In keinem der beiden Modi erhält jemand die eigene verdiente Erfahrung
    -- zurück.
    -- Optionen: mirror, split, off
    shareExperience = "mirror",  -- So gelangt verdiente Erfahrung zu den anderen Mitgliedern: mirror gibt allen, was ein beliebiges Mitglied verdient hat; split sammelt sie und teilt sie gleichmäßig auf; off teilt nichts.

    -- ------------------------------------------------------------------------
    -- Wie viel und wie schnell
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Prozentsatz der geteilten Erfahrung, der tatsächlich gewährt wird; 50 halbiert sie, 0 entspricht off.

    levelCatchUpCeiling = 0,  -- Höchste Stufe, auf die der Stufenabgleich jemanden bringen darf; 0 folgt der höchsten Stufe der Gilde, und 100 entspricht in jedem Fall dem Spielmaximum.

    maxExpPerPass = 0,  -- Größte Erfahrungsmenge, die ein einzelnes Mitglied in einem Durchgang erhalten darf; 0 hebt die Grenze auf, sodass der Stufenabgleich sofort vollständig erfolgen kann.

    syncIntervalSeconds = 5,  -- Sekunden zwischen den Durchgängen; ein längerer Abstand belastet einen ausgelasteten Server weniger und gleicht neue Mitglieder langsamer an.

    minimumGuildSize = 2,  -- Mindestanzahl an Mitgliedern, die eine Gilde braucht, bevor etwas geteilt wird; 2 lässt einen Einzelspieler unverändert.

    -- ------------------------------------------------------------------------
    -- Sicherheit und Diagnose
    -- ------------------------------------------------------------------------

    -- Bei on führt das Mod alles außer dem Schreiben aus: Es liest die Gilde
    -- ein, berechnet genau, was es jedem Mitglied gewähren würde, und gibt
    -- diesen Plan in UE4SS.log aus. Nichts davon gelangt in einen Spielstand.
    -- Lies erst einige Durchgänge lang mit, bevor du es ausschaltest, denn
    -- nichts, was dieses Mod schreibt, lässt sich zurücknehmen.
    -- Optionen: on, off
    dryRun = "on",  -- Protokolliert jede Änderung, die das Mod vornehmen würde, ohne sie vorzunehmen; on ist der sichere Weg, um zu sehen, was das Mod mit deinem Spielstand tun würde.

    -- Bei jedem Spielstart fragt das Mod alkeari.com nach der neuesten
    -- veröffentlichten Version und meldet sie nur dann im Bildschirmprotokoll
    -- des Spiels, wenn es eine neuere gibt. Außer der Anfrage wird nichts
    -- gesendet. Wenn du es während einer Sitzung ausschaltest, bleibt eine noch
    -- ausstehende Meldung aus; wenn du es einschaltest, gilt das ab dem
    -- nächsten Spielstart.
    checkForUpdates = true,  -- Legt fest, ob das Mod dich benachrichtigt, wenn eine neuere Version davon veröffentlicht wird.

    -- Optionen: quiet, normal, verbose
    logging = "normal",  -- Wie viel dieses Mod im UE4SS-Protokoll ausgibt; quiet lässt die Lademeldung, Warnungen und Probleme weiterhin erscheinen.
}
