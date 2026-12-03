# Установка NixOS на Intel Mac с T2

## Запись флешки в macOS

Посмотрите номер флешки командой `diskutil list external physical`. В командах ниже замените `N` на этот номер. `dd` перезапишет весь выбранный накопитель.

```sh
diskutil unmountDisk /dev/diskN
sudo dd if=nixos-t2-iso-minimal-installer.iso of=/dev/rdiskN bs=4m status=progress
diskutil eject /dev/diskN
```

## Загрузка и установка

1. Сделайте резервную копию. Чтобы сохранить macOS, освободите место под Linux в macOS. В мастере выбирайте **Install in unallocated space** или заранее подготовленные разделы через **Use existing partitions**. Для общего EFI-раздела снимите галочку форматирования. Пункт **Create a new layout (erase disk)** стирает весь выбранный диск.
2. Загрузитесь в macOS Recovery с `⌘R`. В **Startup Security Utility** установите **No Security** и разрешите загрузку с внешних носителей. Перезапустите Mac с зажатой `⌥` и выберите **EFI Boot** на флешке. [Инструкция t2linux](https://wiki.t2linux.org/guides/preinstall/)
3. Подключите интернет. В публичном ISO прошивку Broadcom для встроенных Wi-Fi и Bluetooth можно получить с помощью `get-apple-firmware`. Если macOS сохранилась, выберите **Retrieve the firmware directly from macOS**. Для загрузки образа восстановления Apple нужен Ethernet или USB-модем телефона. [Способы получения прошивки](https://wiki.t2linux.org/distributions/nixos/installation/#wi-fi-and-bluetooth-setup)

   ```sh
   sudo mkdir -p /lib/firmware/brcm
   sudo get-apple-firmware
   nmtui
   ```

   В личном ISO, собранном с `WITH_APPLE_FIRMWARE=1`, сразу откройте `nmtui`.
4. Запустите мастер командой `sudo /iso/nixos-installer`. Выберите UEFI, диск, имя пользователя и настройки сети. Для Wi-Fi в установленной системе включите NetworkManager. На шаге **Review changes** сформируйте план и проверьте устройства и отметки форматирования перед **Apply installation plan**. [Режимы разметки](https://github.com/acup1/nixos-installer/blob/v0.5.7/README.md#установка-на-отдельный-диск-или-раздел)
5. Задайте пароль, дождитесь сообщения об успешной установке и перезагрузитесь без флешки. При необходимости снова удерживайте `⌥` и выберите запись NixOS. Установщик подключит `/etc/nixos/apple-t2.nix` и перенесёт полученную прошивку в `/etc/nixos/firmware/brcm`.
