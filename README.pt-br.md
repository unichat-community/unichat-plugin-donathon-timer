# Donathon Timer

Plugin do UniChat para lives de donathon e subathon: um timer de contagem regressiva que ganha tempo e pontos com bits da Twitch, doações e membros do YouTube.

Requer UniChat >= 1.5.0-rc.5.

## Widgets

- `timer`: tempo restante, status do timer, total de pontos e um selo `2x` quando o modo dobro está ativo. Mostra uma notificação para cada doação, membro e presente. O rótulo dos pontos e os textos das notificações são campos do widget.
- `display`: configurações atuais, status do timer, total de pontos, tempo total e modo dobro.

## Tempo e pontos

O valor de cada evento é dividido pelo limite, arredondado para baixo e multiplicado pelo valor "a adicionar":

- Bits da Twitch (configurações Twitch Bits): número de bits.
- Doações do YouTube (configurações Donate): valor da doação.
- Membros (configurações Sponsorship): 1 por membro; para presentes, o número de membros presenteados.

Com os valores padrão, 250 bits adicionam 2 pontos e 14 minutos.

O modo dobro dobra os minutos adicionados por eventos. Pontos e adições manuais não são dobrados.

O tempo pausado não é contado: `resume` continua a contagem de onde parou.

Bits, doações e membros só contam com o timer em andamento ou pausado. Quando o tempo acaba, o timer para: eles deixam de contar e `!donathon begin` inicia um novo donathon sem `reset`. Depois que o tempo acaba, `addminutes` e `addseconds` reiniciam o timer com o tempo adicionado como tempo restante; `addpoints` adiciona pontos sem reiniciar o timer. Antes do `begin` ou depois do `reset`, `addminutes` e `addseconds` não iniciam o timer.

## Comandos

Digitados no chat. `begin` e `reset` são só para o dono do canal; os outros comandos também funcionam para moderadores.

| Comando                           | Efeito                                                               |
| --------------------------------- | -------------------------------------------------------------------- |
| `!donathon begin`                 | Inicia o timer com 3 horas e 0 pontos. O timer precisa estar parado. |
| `!donathon reset`                 | Para o timer e zera tempo e pontos.                                  |
| `!donathon pause`                 | Pausa o timer em andamento.                                          |
| `!donathon resume`                | Retoma o timer pausado.                                              |
| `!donathon double`                | Liga ou desliga o modo dobro.                                        |
| `!donathon addminutes <minutes>`  | Adiciona minutos ao timer.                                           |
| `!donathon addseconds <seconds>`  | Adiciona segundos ao timer.                                          |
| `!donathon addpoints <points>`    | Adiciona pontos.                                                     |
| `!donathon set <setting> <value>` | Altera uma configuração.                                             |

## Configurações

Editáveis na página de settings do plugin ou com `!donathon set`, usando o nome da configuração ou seu alias. Os valores são números inteiros: limites >= 1, valores "a adicionar" >= 0.

| Página de settings                  | Configuração                    | Alias   | Padrão |
| ----------------------------------- | ------------------------------- | ------- | ------ |
| Sponsorship -> Points -> Threshold  | `sponsorship_points_threshold`  | `spt`   | 1      |
| Sponsorship -> Points -> To add     | `sponsorship_points_to_add`     | `spta`  | 1      |
| Sponsorship -> Minutes -> Threshold | `sponsorship_minutes_threshold` | `smt`   | 1      |
| Sponsorship -> Minutes -> To add    | `sponsorship_minutes_to_add`    | `smta`  | 5      |
| Twitch Bits -> Points -> Threshold  | `twitch_bits_points_threshold`  | `tbpt`  | 100    |
| Twitch Bits -> Points -> To add     | `twitch_bits_points_to_add`     | `tbpta` | 1      |
| Twitch Bits -> Minutes -> Threshold | `twitch_bits_minutes_threshold` | `tbmt`  | 100    |
| Twitch Bits -> Minutes -> To add    | `twitch_bits_minutes_to_add`    | `tbmta` | 7      |
| Donate -> Points -> Threshold       | `donate_points_threshold`       | `dpt`   | 7      |
| Donate -> Points -> To add          | `donate_points_to_add`          | `dpta`  | 1      |
| Donate -> Minutes -> Threshold      | `donate_minutes_threshold`      | `dmt`   | 1      |
| Donate -> Minutes -> To add         | `donate_minutes_to_add`         | `dmta`  | 1      |

## Licença

Este projeto é livre e de código aberto sob a [Eclipse Public License 2.0](./LICENSE).
