-- ============================================================================
-- Paramètres de Shared Progress
-- Modifiez les valeurs et enregistrez le fichier. Le mod relit ce fichier
-- pendant que le jeu tourne et applique la modification au passage suivant ;
-- aucun redémarrage n'est nécessaire. Peu importe que vous modifiiez le fichier
-- dans un éditeur de texte ou depuis un écran de paramètres en jeu. Une valeur
-- incorrecte ne bloque pas le mod : il consigne une ligne indiquant l'erreur et
-- conserve la valeur par défaut de cette entrée. Si le fichier ne peut pas être
-- lu (par exemple, s'il a été enregistré à moitié ou s'il manque une virgule),
-- les paramètres déjà appliqués restent exactement tels quels. Une mise à jour
-- du mod réinstalle ce fichier avec les valeurs par défaut ; réappliquez vos
-- modifications ensuite. Tant que ce fichier est strictement identique à celui
-- fourni, le mod le remplace une seule fois par la copie dans la langue de
-- votre jeu, lors du premier chargement d'un monde. Une fois que vous l'avez
-- modifié, il n'y touche plus.
--
-- Si vous utilisez aussi le mod Universal Config Manager, chaque paramètre de
-- ce fichier peut être modifié en jeu, dans Options, Mod Configs. Shared
-- Progress n'en a pas besoin et n'en aura jamais besoin : ce fichier fait foi.
--
-- ---------------------------------------------------------------------------
-- OÙ LE MOD FONCTIONNE ET CE QU'IL PEUT OU NON ANNULER
-- ---------------------------------------------------------------------------
-- Shared Progress ne fonctionne que là où se trouve l'autorité du monde : dans
-- votre partie en solo, dans celle de l'hôte en coopération ou sur le serveur
-- dédié. Sur un client, il ne fait absolument rien et ne lit pas ce fichier ;
-- c'est donc la copie de l'hôte ou du serveur qui décide pour tout le monde.
--
-- Tout ce que ce mod peut faire est irréversible. Palworld ne permet pas à un
-- mod de supprimer un déblocage de technologie ni de retirer de l'expérience.
-- Un membre qui reçoit l'un ou l'autre le conserve donc : quitter la guilde ne
-- reprend rien, pas plus que désactiver un paramètre. C'est pourquoi dryRun est
-- activé au départ. Laissez-le activé pendant une session, lisez les lignes
-- [SharedProgress] dans UE4SS.log, puis décidez.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- Ce qui est partagé
    -- ------------------------------------------------------------------------

    -- Les technologies débloquées de la guilde sont regroupées et proposées à
    -- tous ses membres. Le jeu décide lui-même si un membre peut obtenir
    -- chacune d'elles, exactement comme sur l'écran des technologies : le
    -- niveau, les technologies prérequises, le boss de tour et la recherche du
    -- laboratoire de guilde restent requis, tout comme le coût en points. Un
    -- membre qui ne remplit pas encore les conditions garde la technologie en
    -- attente pour un passage ultérieur.
    -- Options: on, off
    shareTechnology = "on",  -- Partage entre les membres de la guilde l'ensemble des technologies débloquées ; personne n'en perd jamais.

    -- Palworld ne stocke pas le niveau : il est calculé à partir de
    -- l'expérience. Ainsi, « partager le niveau » signifie uniquement accorder
    -- une fois à un membre l'expérience qui lui manque pour atteindre le niveau
    -- le plus élevé de la guilde. Le niveau de personne ne peut jamais baisser.
    -- Options: catch_up, off
    shareLevel = "catch_up",  -- Fait atteindre le niveau le plus élevé de la guilde aux membres qui en sont en dessous ; off laisse le niveau de chacun inchangé.

    -- mirror : chaque membre reçoit aussi ce que gagne n'importe quel autre
    --   membre ; l'expérience totale de la guilde est donc multipliée par le
    --   nombre de membres.
    -- split : toute l'expérience gagnée pendant l'intervalle est regroupée et
    --   répartie à parts égales. Le total de la guilde ne change pas et les
    --   joueurs rapides compensent les plus lents.
    -- Dans les deux modes, personne ne reçoit à nouveau sa propre expérience
    -- gagnée.
    -- Options: mirror, split, off
    shareExperience = "mirror",  -- Comment l'expérience gagnée parvient aux autres membres : mirror donne à tous ce qu'un membre a gagné ; split la regroupe et la répartit à parts égales ; off ne partage rien.

    -- ------------------------------------------------------------------------
    -- Quantité et fréquence
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Pourcentage de l'expérience partagée effectivement accordée ; 50 la réduit de moitié, et 0 équivaut à off.

    levelCatchUpCeiling = 0,  -- Niveau maximal que le rattrapage peut faire atteindre ; 0 suit le niveau le plus élevé de la guilde, et 100 correspond dans tous les cas au maximum du jeu.

    maxExpPerPass = 0,  -- Quantité maximale d'expérience qu'un membre peut recevoir en un passage ; 0 supprime la limite et permet au rattrapage d'aboutir en une fois.

    syncIntervalSeconds = 5,  -- Nombre de secondes entre les passages ; un intervalle plus long ménage un serveur très sollicité et ralentit le rattrapage d'un nouveau membre.

    minimumGuildSize = 2,  -- Nombre minimum de membres requis dans une guilde avant tout partage ; 2 laisse un joueur solo inchangé.

    -- ------------------------------------------------------------------------
    -- Sécurité et diagnostic
    -- ------------------------------------------------------------------------

    -- Avec on, le mod fait tout sauf écrire : il lit la guilde, calcule
    -- exactement ce qu'il accorderait à chaque membre et affiche ce plan dans
    -- UE4SS.log. Rien n'est inscrit dans la sauvegarde de qui que ce soit.
    -- Observez quelques passages avant de le désactiver, car rien de ce que ce
    -- mod écrit ne peut être repris.
    -- Options: on, off
    dryRun = "on",  -- Consigne chaque modification que le mod ferait sans l'effectuer ; on est le moyen sûr de voir ce que le mod ferait à votre sauvegarde.

    -- À chaque démarrage du jeu, le mod demande une fois à alkeari.com quelle
    -- est la dernière version publiée et le signale dans le journal affiché à
    -- l'écran du jeu uniquement s'il en existe une plus récente. Rien d'autre
    -- n'est envoyé que la requête elle-même. Le désactiver en cours de session
    -- fait taire toute notification encore en attente ; l'activer prend effet
    -- au prochain démarrage du jeu.
    checkForUpdates = true,  -- Indique si le mod vous avertit lorsqu'une version plus récente est publiée.

    -- Options: quiet, normal, verbose
    logging = "normal",  -- Quantité de messages écrits par ce mod dans le journal UE4SS ; quiet conserve la ligne de chargement, les avertissements et les problèmes.
}
