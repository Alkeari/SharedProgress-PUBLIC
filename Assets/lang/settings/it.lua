-- ============================================================================
-- Impostazioni di Shared Progress
-- Modifica i valori e salva. La mod rilegge questo file mentre il gioco è in
-- esecuzione e applica la modifica al passaggio successivo; non serve
-- riavviare, e non fa differenza se modifichi il file in un editor di testo o
-- dalla schermata delle impostazioni nel gioco. Un valore non valido non
-- interrompe mai la mod: registra una riga che indica l’errore e mantiene il
-- valore predefinito per quella voce; se il file non può essere analizzato (un
-- file salvato a metà, una virgola mancante), le impostazioni già in vigore
-- restano esattamente come sono. Un aggiornamento della mod reinstalla questo
-- file con i valori predefiniti: applica di nuovo le tue modifiche. Finché
-- questo file è esattamente come fornito, la mod lo sostituisce una sola volta
-- con la copia nella lingua del gioco, al primo caricamento di un mondo; dopo
-- che lo modifichi, non viene più toccato.
--
-- Se usi anche la mod Universal Config Manager, puoi modificare ogni
-- impostazione di questo file dal gioco, in Opzioni, Mod Configs. Shared
-- Progress non ne ha bisogno e non ne avrà mai bisogno: questo file è la fonte
-- ufficiale.
--
-- ---------------------------------------------------------------------------
-- DOVE VIENE ESEGUITA E COSA PUÒ O NON PUÒ ANNULLARE
-- ---------------------------------------------------------------------------
-- Shared Progress viene eseguita solo dove risiede l’autorità del mondo: nel
-- tuo gioco in giocatore singolo, nel gioco dell’host in co-op o sul server
-- dedicato. Su un client non fa assolutamente nulla e questo file non viene
-- letto, quindi è la copia di questo file dell’host o del server a decidere per
-- tutti.
--
-- Tutto ciò che questa mod può fare è irreversibile. Palworld non offre a una
-- mod alcun modo per rimuovere una tecnologia sbloccata o sottrarre esperienza,
-- quindi un membro che riceve una delle due cose la mantiene: lasciare la gilda
-- non toglie nulla, e nemmeno disattivare un’impostazione. Per questo dryRun
-- inizia su on. Lascialo su on per una sessione, leggi le righe
-- [SharedProgress] in UE4SS.log e solo dopo decidi.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Cosa viene condiviso
    -- ------------------------------------------------------------------------

    -- Le tecnologie sbloccate della gilda vengono riunite e offerte a ogni
    -- membro. È il gioco stesso a decidere se un membro può avere ciascuna
    -- tecnologia, esattamente come nella schermata delle tecnologie: continuano
    -- ad applicarsi il livello, la tecnologia prerequisita, il boss della torre
    -- e la ricerca del laboratorio di gilda, così come il costo in punti. Un
    -- membro che non è ancora pronto mantiene la tecnologia in attesa per un
    -- passaggio successivo.
    -- Opzioni: on, off
    shareTechnology = "on",  -- Condivide le tecnologie sbloccate tra la gilda, come unione; nessuno ne perde mai una.

    -- Il livello non è memorizzato in Palworld: viene calcolato
    -- dall’esperienza. Quindi «condividere il livello» può significare solo
    -- assegnare una volta a un membro l’esperienza che gli manca per
    -- raggiungere il livello più alto della gilda, e non può mai abbassare il
    -- livello di nessuno.
    -- Opzioni: catch_up, off
    shareLevel = "catch_up",  -- Porta i membri sotto il livello più alto della gilda fino a quel livello; off lascia invariato il livello di ogni membro.

    -- mirror: ciò che guadagna un membro viene ricevuto anche da tutti gli
    --   altri, quindi l’esperienza totale della gilda si moltiplica per il
    --   numero di membri.
    -- split: tutto ciò che viene guadagnato nell’intervallo viene raccolto e
    --   diviso equamente, quindi l’esperienza totale della gilda resta
    --   invariata e il giocatore più veloce sostiene quello più lento.
    -- In entrambe le modalità, nessuno riceve mai di nuovo la propria
    -- esperienza guadagnata.
    -- Opzioni: mirror, split, off
    shareExperience = "mirror",  -- Come l’esperienza guadagnata raggiunge gli altri membri: mirror dà a tutti ciò che ha guadagnato un membro, split raccoglie il totale e lo divide equamente, off non condivide nulla.

    -- ------------------------------------------------------------------------
    -- Quanto e a quale velocità
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Percentuale dell’esperienza condivisa che viene effettivamente assegnata; 50 la dimezza, 0 equivale a off.

    levelCatchUpCeiling = 0,  -- Livello massimo fino al quale il recupero può portare chiunque; 0 segue il livello più alto della gilda, mentre 100 è comunque il massimo del gioco.

    maxExpPerPass = 0,  -- Quantità massima di esperienza che un singolo membro può ricevere in un passaggio; 0 rimuove il limite e permette di completare il recupero tutto in una volta.

    syncIntervalSeconds = 5,  -- Secondi tra un passaggio e l’altro; un intervallo più lungo è meno impegnativo per un server occupato e fa recuperare più lentamente un nuovo arrivato.

    minimumGuildSize = 2,  -- Numero di membri necessario perché una gilda condivida qualcosa; 2 lascia invariato un giocatore solitario.

    -- ------------------------------------------------------------------------
    -- Sicurezza e diagnostica
    -- ------------------------------------------------------------------------

    -- Su on, la mod fa tutto tranne scrivere: legge la gilda, calcola
    -- esattamente cosa assegnerebbe a ogni membro e stampa il piano in
    -- UE4SS.log. Nulla viene salvato nelle partite di nessuno. Leggi alcuni
    -- passaggi prima di disattivarlo, perché nulla di ciò che scrive questa mod
    -- può essere annullato.
    -- Opzioni: on, off
    dryRun = "on",  -- Registra ogni modifica che la mod apporterebbe senza apportarla; on è il modo sicuro per vedere cosa farebbe la mod nella tua partita.

    -- Una volta a ogni avvio del gioco, la mod chiede ad alkeari.com qual è la
    -- versione pubblicata più recente e lo segnala nel registro su schermo del
    -- gioco solo se ne esiste una più recente. Non viene inviato nulla oltre
    -- alla richiesta stessa. Disattivandolo durante una sessione, un avviso
    -- ancora in attesa viene silenziato; attivandolo, diventa effettivo al
    -- successivo avvio del gioco.
    checkForUpdates = true,  -- Indica se la mod ti avvisa quando ne viene pubblicata una versione più recente.

    -- Opzioni: quiet, normal, verbose
    logging = "normal",  -- Quanto questa mod scrive nel log di UE4SS; quiet mantiene la riga di caricamento, gli avvisi e i problemi.
}
