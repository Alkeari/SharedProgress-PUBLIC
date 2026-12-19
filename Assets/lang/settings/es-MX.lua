-- ============================================================================
-- Configuración de Shared Progress
-- Edita los valores y guarda el archivo. El mod vuelve a leerlo mientras el
-- juego está en ejecución y aplica el cambio en la siguiente pasada; no hace
-- falta reiniciar. Da igual si editas el archivo en un editor de texto o desde
-- una pantalla de configuración dentro del juego. Un valor incorrecto no
-- interrumpe el mod: registra una línea que indica el error y conserva el valor
-- predeterminado de esa opción. Si no se puede leer el archivo (por ejemplo,
-- porque se guardó a medias o le falta una coma), la configuración que ya está
-- en vigor se mantiene exactamente igual. Una actualización del mod vuelve a
-- instalar este archivo con los valores predeterminados; vuelve a aplicar tus
-- cambios después. Mientras este archivo siga siendo exactamente igual que
-- cuando se instaló, el mod lo sustituye una sola vez por la copia en el idioma
-- de tu juego, la primera vez que carga un mundo. Después de que lo edites, no
-- volverá a tocarlo.
--
-- Si también usas el mod Universal Config Manager, puedes cambiar toda la
-- configuración de este archivo dentro del juego, en Opciones, Mod Configs.
-- Shared Progress no lo necesita ni lo necesitará nunca: este archivo es la
-- fuente de verdad.
--
-- ---------------------------------------------------------------------------
-- DÓNDE SE EJECUTA Y QUÉ PUEDE Y NO PUEDE DESHACER
-- ---------------------------------------------------------------------------
-- Shared Progress solo se ejecuta donde reside la autoridad del mundo: en tu
-- propia partida en solitario, en la partida del anfitrión en cooperativo o en
-- el servidor dedicado. En un cliente no hace absolutamente nada y no lee este
-- archivo, así que la copia del anfitrión o del servidor es la que decide para
-- todos.
--
-- Todo lo que puede hacer este mod es irreversible. Palworld no permite que un
-- mod elimine una tecnología desbloqueada ni reste experiencia, así que quien
-- reciba cualquiera de las dos cosas la conserva: abandonar el gremio no quita
-- nada, y desactivar una opción tampoco. Por eso dryRun empieza activado.
-- Déjalo activado durante una sesión, lee las líneas [SharedProgress] de
-- UE4SS.log y decide solo después.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Qué se comparte
    -- ------------------------------------------------------------------------

    -- Las tecnologías desbloqueadas del gremio se reúnen y se ofrecen a todos
    -- sus miembros. El propio juego decide si un miembro puede obtener cada
    -- una, igual que en la pantalla de tecnologías: siguen aplicándose el
    -- nivel, las tecnologías requeridas, el jefe de torre y la investigación
    -- del laboratorio del gremio, así como el costo en puntos. Si un miembro
    -- todavía no cumple los requisitos, la tecnología queda pendiente para una
    -- pasada posterior.
    -- Opciones: on, off
    shareTechnology = "on",  -- Comparte entre el gremio el conjunto de tecnologías desbloqueadas; nadie pierde ninguna.

    -- Palworld no almacena el nivel: lo calcula a partir de la experiencia. Por
    -- lo tanto, «compartir nivel» solo puede significar conceder una vez a un
    -- miembro la experiencia que le falta para alcanzar el nivel más alto del
    -- gremio. Nunca puede reducir el nivel de nadie.
    -- Opciones: catch_up, off
    shareLevel = "catch_up",  -- Sube al nivel más alto del gremio a los miembros que estén por debajo; off deja intacto el nivel de cada miembro.

    -- mirror: Cada miembro recibe también lo que gana cualquier otro, así que
    --   la experiencia total del gremio se multiplica por el número de
    --   miembros.
    -- split: Se reúne toda la experiencia ganada durante el intervalo y se
    --   reparte por igual. El total del gremio no cambia y los jugadores más
    --   avanzados ayudan a los que van más lento.
    -- En ninguno de los dos modos alguien vuelve a recibir lo que ganó por su
    -- cuenta.
    -- Opciones: mirror, split, off
    shareExperience = "mirror",  -- Cómo llega la experiencia ganada a los demás miembros: mirror da a todos lo que haya ganado cualquier miembro; split la reúne y la reparte por igual; off no comparte nada.

    -- ------------------------------------------------------------------------
    -- Cuánto y a qué ritmo
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Porcentaje de la experiencia compartida que se concede realmente; 50 la reduce a la mitad y 0 equivale a off.

    levelCatchUpCeiling = 0,  -- Nivel máximo al que puede llegar alguien con el ajuste de nivel; 0 sigue el nivel más alto del gremio y 100 equivale al máximo del juego en cualquier caso.

    maxExpPerPass = 0,  -- Mayor cantidad de experiencia que puede recibir un miembro en una pasada; 0 elimina el límite y permite completar el ajuste de nivel de una sola vez.

    syncIntervalSeconds = 5,  -- Segundos entre pasadas; un intervalo más largo afecta menos a un servidor con mucha actividad y tarda más en poner al día a quien acaba de incorporarse.

    minimumGuildSize = 2,  -- Número mínimo de miembros que necesita un gremio para compartir algo; 2 deja sin cambios a quien juega en solitario.

    -- ------------------------------------------------------------------------
    -- Seguridad y diagnóstico
    -- ------------------------------------------------------------------------

    -- Con on, el mod hace todo excepto escribir: lee el gremio, calcula
    -- exactamente lo que concedería a cada miembro e imprime el plan en
    -- UE4SS.log. Nada llega al guardado de nadie. Observa varias pasadas antes
    -- de desactivarlo, porque no se puede revertir nada de lo que escriba este
    -- mod.
    -- Opciones: on, off
    dryRun = "on",  -- Registra cada cambio que haría el mod sin realizarlo; on es la forma segura de ver qué haría el mod en tu guardado.

    -- Al iniciar el juego, el mod pregunta una vez a alkeari.com cuál es la
    -- versión publicada más reciente y solo lo indica en el registro en
    -- pantalla del juego si existe una más nueva. No se envía nada aparte de la
    -- propia solicitud. Si lo desactivas durante la sesión, se silencia
    -- cualquier aviso pendiente; si lo activas, surtirá efecto la próxima vez
    -- que inicies el juego.
    checkForUpdates = true,  -- Indica si el mod te avisa cuando se publica una versión más reciente.

    -- Opciones: quiet, normal, verbose
    logging = "normal",  -- Cuánto escribe este mod en el registro de UE4SS; quiet mantiene la línea de carga, las advertencias y los problemas.
}
