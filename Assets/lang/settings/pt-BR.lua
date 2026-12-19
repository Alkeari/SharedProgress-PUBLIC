-- ============================================================================
-- Configurações do Shared Progress
-- Edite os valores e salve. O mod relê este arquivo enquanto o jogo está em
-- execução e aplica a alteração na próxima passagem; não é preciso reiniciar, e
-- tanto faz se você editar o arquivo em um editor de texto ou na tela de
-- configurações dentro do jogo. Um valor inválido nunca interrompe o mod: ele
-- registra uma linha indicando o erro e mantém o valor padrão daquela entrada;
-- se o arquivo não puder ser analisado (um arquivo salvo pela metade, uma
-- vírgula ausente), as configurações já em vigor permanecem exatamente como
-- estão. Uma atualização do mod reinstala este arquivo com os valores padrão;
-- reaplique suas alterações depois. Enquanto este arquivo estiver exatamente
-- como foi instalado, o mod o substitui uma vez pela cópia no idioma do seu
-- jogo, na primeira vez que carrega um mundo; depois que você o edita, ele
-- nunca mais é alterado.
--
-- Se você também usa o mod Universal Config Manager, todas as configurações
-- deste arquivo podem ser alteradas dentro do jogo, em Opções, Mod Configs. O
-- Shared Progress não precisa dele e nunca precisará: este arquivo é a fonte
-- oficial.
--
-- ---------------------------------------------------------------------------
-- ONDE É EXECUTADO E O QUE PODE OU NÃO DESFAZER
-- ---------------------------------------------------------------------------
-- O Shared Progress é executado somente onde está a autoridade do mundo: no seu
-- próprio jogo no modo solo, no jogo do anfitrião em co-op ou no servidor
-- dedicado. Em um cliente, ele não faz absolutamente nada e este arquivo não é
-- lido; portanto, a cópia deste arquivo do anfitrião ou do servidor é que
-- decide por todos.
--
-- Tudo o que este mod pode fazer é irreversível. Palworld não dá a um mod
-- nenhuma forma de remover uma tecnologia desbloqueada ou subtrair experiência,
-- então um membro que recebe qualquer uma delas fica com ela: sair da guilda
-- não retira nada, e desligar uma configuração também não. Por isso, dryRun
-- começa em on. Deixe-o em on por uma sessão, leia as linhas [SharedProgress]
-- em UE4SS.log e só então decida.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- O que é compartilhado
    -- ------------------------------------------------------------------------

    -- As tecnologias desbloqueadas da guilda são reunidas e oferecidas a todos
    -- os membros. O próprio jogo decide se um membro pode ter cada uma,
    -- exatamente como faz na tela de tecnologia: nível, tecnologia
    -- pré-requisito, chefe de torre e pesquisa do laboratório da guilda
    -- continuam valendo, assim como o custo em pontos. Um membro que ainda não
    -- pode recebê-la mantém a tecnologia pendente para uma passagem posterior.
    -- Opções: on, off
    shareTechnology = "on",  -- Compartilha as tecnologias desbloqueadas da guilda como uma união; ninguém perde uma tecnologia.

    -- O nível não é armazenado em Palworld: ele é calculado a partir da
    -- experiência. Portanto, “compartilhar nível” só pode significar conceder
    -- uma vez a experiência que falta para um membro alcançar o nível mais alto
    -- da guilda, e nunca pode reduzir o nível de ninguém.
    -- Opções: catch_up, off
    shareLevel = "catch_up",  -- Eleva até o nível mais alto da guilda os membros que estão abaixo dele; off mantém o nível de cada membro como está.

    -- mirror: tudo o que qualquer membro ganha também é recebido por todos os
    --   outros, então a experiência total da guilda se multiplica pelo número
    --   de membros.
    -- split: tudo o que é ganho no intervalo é reunido e dividido igualmente,
    --   então a experiência total da guilda não muda e o jogador mais rápido
    --   sustenta o mais lento.
    -- Em qualquer modo, ninguém recebe de volta a própria experiência que
    -- ganhou.
    -- Opções: mirror, split, off
    shareExperience = "mirror",  -- Como a experiência ganha chega aos outros membros: mirror dá a todos o que qualquer membro ganhou, split reúne tudo e divide igualmente, off não compartilha nada.

    -- ------------------------------------------------------------------------
    -- Quanto e com que rapidez
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Porcentagem da experiência compartilhada que é realmente concedida; 50 a reduz pela metade, 0 equivale a off.

    levelCatchUpCeiling = 0,  -- Nível máximo até o qual a recuperação pode elevar alguém; 0 acompanha o nível mais alto da guilda, e 100 é o máximo do jogo de qualquer forma.

    maxExpPerPass = 0,  -- Maior quantidade de experiência que um único membro pode receber em uma passagem; 0 remove o limite e permite concluir a recuperação de uma vez.

    syncIntervalSeconds = 5,  -- Segundos entre as passagens; um intervalo maior pesa menos em um servidor movimentado e faz um novo membro alcançar os demais mais devagar.

    minimumGuildSize = 2,  -- Quantidade de membros necessária para a guilda compartilhar algo; 2 mantém um jogador solo sem alterações.

    -- ------------------------------------------------------------------------
    -- Segurança e diagnóstico
    -- ------------------------------------------------------------------------

    -- Em on, o mod faz tudo menos escrever: lê a guilda, calcula exatamente o
    -- que concederia a cada membro e imprime esse plano em UE4SS.log. Nada é
    -- gravado no salvamento de ninguém. Leia algumas passagens antes de
    -- desligá-lo, pois nada que este mod grava pode ser desfeito.
    -- Opções: on, off
    dryRun = "on",  -- Registra cada alteração que o mod faria sem realizá-la; on é a forma segura de ver o que o mod faria no seu salvamento.

    -- Uma vez a cada inicialização do jogo, o mod consulta alkeari.com para
    -- saber qual é a versão publicada mais recente e só a anuncia no registro
    -- na tela do jogo quando existe uma versão mais nova. Nada é enviado além
    -- da própria solicitação. Desligá-lo durante uma sessão silencia um aviso
    -- ainda pendente; ligá-lo entra em vigor na próxima inicialização do jogo.
    checkForUpdates = true,  -- Indica se o mod avisa você quando uma versão mais nova dele é publicada.

    -- Opções: quiet, normal, verbose
    logging = "normal",  -- Quanto este mod escreve no log do UE4SS; quiet mantém a linha de carregamento, os avisos e os problemas.
}
