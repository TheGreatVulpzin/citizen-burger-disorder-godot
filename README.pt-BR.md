[Read the README in English here! / Leia o README em inglês aqui!](README.md)

<!-- Logo: docs/images/logo.png -->

# Citizen Burger Disorder: Godot Edition

[![Release](https://img.shields.io/github/v/release/murilopime/citizen-burger-disorder-godot)](https://github.com/murilopime/citizen-burger-disorder-godot/releases)
[![Downloads](https://img.shields.io/github/downloads/murilopime/citizen-burger-disorder-godot/total)](https://github.com/murilopime/citizen-burger-disorder-godot/releases)
![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)
![Language: GDScript](https://img.shields.io/badge/language-GDScript-478CBF)
![Platform: Windows x64](https://img.shields.io/badge/platform-Windows%20x64-lightgrey)
![Last commit](https://img.shields.io/github/last-commit/murilopime/citizen-burger-disorder-godot)
![Rats: yes](https://img.shields.io/badge/rats-yes-8B5A2B)

### O jogo de hambúrguer dos braços esticados voltou, agora na Godot!!

Este é um port de fã do Citizen Burger Disorder (2014), da Unity 4.5 para a Godot 4.8. Você cuida de uma hamburgueria com dois braços compridos demais: cozinhe, monte, sirva, lave os pratos e tente não botar fogo na cozinha. Sozinho ou com até 8 jogadores!

<!-- GIF: docs/images/gameplay.gif, alt "Montando um hambúrguer e servindo" -->

Ele se baseia no [código restaurado](https://github.com/ThisIsNotAPeople/Citizen-Burger-Disorder) do jogo original.

## O Que Mudou?

- **Multiplayer sem servidor:** Os servidores originais já eram faz tempo. Agora um jogador cria a partida, os outros digitam o endereço e pronto. Com chat, kick e ban!
- **Clientes e ratos mais espertos:** Eles acham o próprio caminho, então ninguém mais atravessa a vitrine.
- **Um sol de verdade:** Ele cruza o céu durante o dia, e a luz e as sombras vão junto.
- **Lugar para desenhar:** Um bloco de notas com folhas que dá para arrancar, e um quadro branco com quatro canetas. Todo mundo vê o que você desenha (foi mal).
- **Um espelho na pia:** O único lugar onde você vê o seu personagem, com o uniforme e o crachá.
- **Paredes sólidas:** As mãos param nas paredes e nos balcões, e a comida não fica mais presa dentro deles.
- **Pagamento justo (próxima versão):** O cliente paga pela qualidade do hambúrguer, não pela sorte. Hambúrguer gigante paga bem mais!

Quer a lista completa? Veja o [log de atualização](CHANGELOG.md).

<!-- Imagem: docs/images/whiteboard.png, alt "Um desenho no quadro branco" -->

## Início Rápido

### Só Quer Jogar?

1. Baixe o `CitizenBurgerDisorder.exe` em [Releases](https://github.com/murilopime/citizen-burger-disorder-godot/releases/latest).
2. Abra. Não precisa instalar nada.
3. Se o Windows reclamar, clique em **Mais informações** e depois em **Executar assim mesmo**. O jogo não tem assinatura digital.
4. Clique em **Play**.

Os controles são estranhos de propósito, então aqui vai o básico:

| Tecla | O que faz |
| --- | --- |
| WASD | Anda (segure Shift para correr). |
| Segurar Q / E | Estica o braço esquerdo / direito. |
| Botão esquerdo / direito do mouse | Agarra com aquela mão. Solte para largar. |
| Esc | Menu de pausa. O jogo não para! |

O braço aponta um pouco acima de onde você olha, então olhe para baixo para pegar a comida no balcão.

### Ou Jogar com os Amigos?

1. Todo mundo baixa a mesma versão.
2. Quem vai criar a partida clica em **Multiplayer**, escolhe o número de jogadores e clica em **Host a Game**.
3. Na partida, essa pessoa aperta Esc e passa o endereço para os outros.
4. Os outros clicam em **Multiplayer**, digitam o endereço e clicam em **Join**.

Não conectou? Abra a porta UDP 25001 no firewall e no roteador de quem criou a partida, ou coloque todo mundo no Radmin VPN ou no Hamachi.

Os outros controles, o extintor e o Debug Mode estão em [Como Jogar](docs/how-to-play.md) (em inglês).

## Desenvolvimento

Esses documentos estão em inglês.

- [Como Compilar](docs/development.md): abra `godot/project.godot` na Godot 4.8 e aperte F5, ou gere o `.exe`.
- [Como Portar um Script](docs/porting.md): o conversor da Unity e os scripts.
- [Como Testar](docs/testing.md)
- [Estado do Projeto](docs/progress.md)
- [Log de Atualização](CHANGELOG.md)

## Projetos Relacionados

| Projeto | Descrição |
| --- | --- |
| [Citizen Burger Disorder](https://github.com/ThisIsNotAPeople/Citizen-Burger-Disorder) | O código da Unity restaurado, por Ninter, Stepan-Main e DarKer. Este port existe por causa dele. |
| [Citizen Burger Disorder (Reverse Engineered)](https://gamejolt.com/games/citizen-burger-disorder-reverse-engineered/471596) | A página deles no Game Jolt. |

## Licença

<!-- To decide by murilopime: the repository has no LICENSE file. -->

O plugin [Godot AI](https://github.com/hi-godot/godot-ai), em `godot/addons/godot_ai/`, usa a licença MIT.

## Aviso

O Citizen Burger Disorder foi criado por Kritz (Nick Blackburn). Este port não é oficial e é feito por fãs. Todos os direitos do jogo original, dos modelos, dos sons e das texturas continuam com o criador.

## Aviso de IA

Este port foi feito com a ajuda do Claude Code.
