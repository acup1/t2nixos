# Apple T2

Выберите `apple-t2` в каталоге установщика или добавьте импорт в `modules` вашего `config.nix`.

```nix
(import (modulesRoot + "/apple-t2"))
```

Для обычной конфигурации NixOS скопируйте `nixos.nix` как `apple-t2.nix` в каталог
системной конфигурации и добавьте `./apple-t2.nix` в её `imports` перед установкой.
Если этот импорт уже есть в `hardware-configuration.nix`, дополнительный импорт из
каталога не нужен.

Модуль рассчитан на Intel Mac с чипом Apple T2. Он использует ревизию
`nixos-hardware` из ISO t2linux v6.18.35 и ветку ядра Linux 6.18 с патчами T2.
Драйвер `apple-bce` загружается в initrd для встроенной клавиатуры. Патчи ядра
добавляют поддержку трекпада, а профили t2-better-audio подключаются через PipeWire.
Touch Bar на моделях с ним обслуживает tiny-dfr. [Модуль nixos-hardware](https://github.com/NixOS/nixos-hardware/blob/875776f0252fcb8618bb948640a0d1f7a5b362be/apple/t2/default.nix)

## Wi-Fi и Bluetooth

При сборке модуль использует закреплённую в `nixos-kait2en` прошивку Broadcom для
BCM4364 и BCM4377. Файлы для BCM4355 C1 добавлены из пакета `apple-bcm-firmware`
v14.0. [Конфигурация nixos-kait2en](https://github.com/gmglbn-0/nixos-kait2en/blob/main/modules/firmware.nix) · [Пакет apple-bcm-firmware](https://github.com/NoaHimesaka1873/apple-bcm-firmware/releases/tag/v14.0)

Наш ISO копирует прошивку в `firmware/brcm` рядом с `apple-t2.nix` до сборки
целевой системы. Модуль использует этот каталог локально. Для установки через
каталог компонентов путь можно задать в конфигурации хоста.

```nix
hardware.apple-t2.localFirmware = ./firmware/brcm;
```

Чтобы использовать прошивку из образа восстановления Apple, включите
`hardware.apple-t2.firmware.enable`. Образ по умолчанию соответствует macOS
Sonoma. Если для вашей модели нужны файлы из Monterey или Ventura, установите
`hardware.apple-t2.firmware.version` в `"monterey"` или `"ventura"`.
[Инструкция t2linux по извлечению прошивки](https://wiki.t2linux.org/distributions/nixos/installation/#wi-fi-and-bluetooth-setup)
