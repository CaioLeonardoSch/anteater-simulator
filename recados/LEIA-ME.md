# Recados do F1

Recados que o Caio escreve **de dentro do jogo**, para o Claude corrigir. Só
existem no PC dele: `novos/` e `feitos/` ficam fora do Git.

## Para o Caio

1. Rode o jogo pelo editor do Godot (**F5**).
2. Viu algo errado? **F1**, escreva e **Enter**. `Shift+Enter` pula linha e
   `Esc` cancela. O jogo volta de onde parou.
3. Quando terminar de jogar, cole no Claude Code aberto nesta pasta:

```text
Leia recados/LEIA-ME.md e resolva os recados novos.
```

Juntar vários recados e pedir uma vez só gasta menos do que mandar um por um.
Se quiser que cada recado seja resolvido assim que chega, peça:

```text
Leia recados/LEIA-ME.md e fique vigiando os recados enquanto eu jogo.
```

A correção só aparece no jogo depois de fechar e abrir de novo.

## Para o Claude

Cada pasta em `novos/` é um recado:

| Arquivo | O que tem |
|---|---|
| `recado.md` | o texto do Caio e a situação (tela, posição, o que estava na mira, progresso, habilidades) |
| `tela.jpg` | a tela no instante do F1, antes de a caixa abrir |
| `jogo.json` | o jogo naquele instante (não existe se o F1 foi no menu inicial) |

1. Leia todos os recados novos antes de começar: vários podem ser o mesmo
   problema. Olhe sempre a foto.
2. Para voltar à situação, use o comando do fim do `recado.md`. Com
   `--captures=4:arquivo.png --quit` ele tira uma foto e fecha. Nesse modo
   nada é salvo: os jogos do Caio não mudam. As formigas voltam nas mesmas
   quantidades, mas não nos mesmos lugares.
3. Corrija, confira do mesmo ponto e faça um commit por problema.
4. Mova a pasta do recado para `recados/feitos/`.
5. No fim, diga em uma ou duas frases o que mudou em cada um. Se um recado
   não estiver claro ou for uma decisão de design, pergunte e deixe em `novos/`.

Para vigiar, rode isto em segundo plano; ele termina quando chega um recado.
Resolva e rode de novo:

```bash
until [ -n "$(ls recados/novos 2>/dev/null)" ]; do sleep 3; done; ls recados/novos
```

Os recados que ficaram em `novos/` à espera de resposta fazem o comando
terminar na hora: resolva-os com o Caio antes de voltar a vigiar.
