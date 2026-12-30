# Apple T2

Выберите `apple-t2` в каталоге установщика или добавьте импорт в `modules` вашего `config.nix`.

```nix
(import (modulesRoot + "/apple-t2"))
```

Для обычной конфигурации NixOS скопируйте `nixos.nix` как `apple-t2.nix` в каталог
системной конфигурации и добавьте `./apple-t2.nix` в её `imports` перед установкой.
Если этот импорт уже есть в `hardware-configuration.nix`, дополнительный импорт из
каталога не нужен.

Модуль рассчитан на Intel Mac с чипом Apple T2. По умолчанию он использует
Linux 6.18.55 с набором патчей T2 для этой версии. Драйвер `t2bce-vhci`
загружается в initrd для встроенной клавиатуры. Патчи ядра добавляют поддержку
трекпада, а профили ALSA для T2 используются через PipeWire. Touch Bar на
моделях с ним обслуживает tiny-dfr. [Модуль nixos-hardware](https://github.com/NixOS/nixos-hardware/blob/97a30ee0974b815496bec7b136af6b945bd65aef/apple/t2/default.nix)

## Клавиатура

По умолчанию `Fn` и левый `Ctrl` меняются местами. Левый и правый `Option` работают как `Super`, а обе клавиши `Command` работают как `Alt`. Настройка действует на все клавиатуры, которые обслуживает драйвер `hid_apple`, включая внешние клавиатуры Apple.

Чтобы вернуть обычную раскладку, в модуле **Apple T2** выключите **Поменять местами Fn и Ctrl, Option и Command** и нажмите **Rebuild**. В конфигурации NixOS можно задать то же значение напрямую.

```nix
hardware.apple-t2.swapModifierKeys = false;
```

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
