# Pomodoro para macOS

[![Swift 6](https://img.shields.io/badge/Swift-6-A52D1F?style=flat-square&logo=swift&logoColor=white)](https://www.swift.org/)
[![SwiftUI](https://img.shields.io/badge/Interface-SwiftUI-155E52?style=flat-square)](https://developer.apple.com/xcode/swiftui/)
[![macOS 14 ou posterior](https://img.shields.io/badge/macOS-14%2B-22282A?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Licença MIT](https://img.shields.io/badge/Licen%C3%A7a-MIT-405B42?style=flat-square)](LICENSE)

Um timer de foco na barra de menus do Mac. Abra o painel com um clique, comece a sessão e acompanhe o tempo restante enquanto trabalha em outros apps.

![Temporizador analógico de cerâmica marfim com mostrador verde-petróleo sobre fundo grafite](docs/pomodoro-cover.png)

## Como funciona

| Fase | Duração inicial | Quando começa |
| --- | ---: | --- |
| Foco | 25 min | Ao clicar em **Iniciar foco** |
| Pausa curta | 5 min | Ao clicar em **Iniciar pausa** depois de um foco |
| Pausa longa | 15 min | Ao clicar em **Iniciar pausa** depois do quarto foco |

- Pause, continue ou reinicie a fase pelo painel. Quando ela termina, um ✓ aparece na barra de menus até você iniciar a próxima.
- Abra **Ajustes** para personalizar as durações, ouvir o toque e escolher se os avisos terão som. Os avisos automáticos seguem as permissões e o modo Foco do macOS.
- Feche o painel enquanto trabalha. A sessão continua e, ao acordar ou reabrir o app, o timer recalcula o tempo a partir do horário de término.
- O painel acompanha a aparência clara ou escura do macOS. O app guarda a sessão e suas preferências no próprio Mac e funciona offline.

## Executar no Mac

Abra [Pomodoro.xcodeproj](Pomodoro.xcodeproj) no Xcode, selecione **My Mac** e pressione **⌘R**. Procure o ícone do timer na barra de menus. O app exige **macOS 14 ou posterior**. Para compilar, use uma versão do Xcode com suporte a **Swift 6**.

<details>
<summary>Compilar e abrir pelo terminal</summary>

Execute os comandos na raiz do projeto.

```sh
xcodebuild -project Pomodoro.xcodeproj -scheme Pomodoro -configuration Release \
  -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Release/Pomodoro.app
```

</details>

## Estrutura do projeto

| Arquivo | Responsabilidade |
| --- | --- |
| [PomodoroApp.swift](Pomodoro/PomodoroApp.swift) | Entrada do app e integração com a barra de menus |
| [PomodoroSession.swift](Pomodoro/PomodoroSession.swift) | Fases, regras de contagem e durações padrão |
| [PomodoroTimer.swift](Pomodoro/PomodoroTimer.swift) | Estado observado pelas telas, persistência e recuperação da sessão |
| [TimerPanel.swift](Pomodoro/TimerPanel.swift) e [SettingsView.swift](Pomodoro/SettingsView.swift) | Painel do timer e janela de ajustes |
| [SessionNotifications.swift](Pomodoro/SessionNotifications.swift) | Agendamento e cancelamento de avisos locais |

## Licença

O projeto é disponibilizado sob a [licença MIT](LICENSE).
