# NixOS для Intel Mac с T2

Консольный live-образ на базе t2linux v6.18.35. В сборке из этой ветки используется `nixos-installer` v0.5.8. Мастер подключает модуль Apple T2 до первой сборки установленной системы.

1. Скачайте ISO и `SHA256SUMS` из [релиза](https://github.com/acup1/t2nixos/releases/latest). В каталоге загрузок проверьте образ командой `shasum -a 256 -c SHA256SUMS`.
2. Запишите ISO на флешку. На целевом Mac зайдите в Recovery через `⌘R`. В **Startup Security Utility** установите **No Security** и разрешите загрузку с внешних носителей.
3. Подключите флешку, включите Mac с зажатой `⌥` и выберите **EFI Boot**. В консоли откройте мастер командой `sudo /iso/nixos-installer`.

[Установка, разметка и настройка Wi-Fi](INSTALL-T2.md)

В установленной системе запустите `nixos-installer`, откройте модуль **Cachix** и выберите нужные кеши. Нажмите **Rebuild**, чтобы применить выбор уже при этой пересборке.

## Сборка

На macOS или Linux нужны `xorriso`, `tar`, `curl` и `sha256sum` либо `shasum`. Из корня репозитория запустите `./build.sh`. Для личного образа со встроенной прошивкой установите Python 3 и `zstd`, затем выполните `WITH_APPLE_FIRMWARE=1 ./build.sh`.

- Ядро и live-система из [t2linux v6.18.35](https://github.com/t2linux/nixos-t2-iso/releases/tag/v6.18.35).
- Бинарник и исходники мастера из [acup1/nixos-installer v0.5.8](https://github.com/acup1/nixos-installer/releases/tag/v0.5.8).
- [Модуль Apple T2](apple-t2/nixos.nix) и [его настройки](apple-t2/README.md).
