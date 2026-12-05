# Деплой прошивки BOX_RELAY

Репозиторий публичный: аддон ESPHome Device Builder в Home Assistant держит
копию конфига и обновляет её из этого репо. Вся логика прошивки — в
`lib/BOX_RELAY.yaml` (подпапка, чтобы аддон не показывал вторую карточку
устройства), в корне лежит только тонкая обёртка `box-relay.yaml`
(её текст — в этом же репо).

Именование: имя устройства ESPHome обязано быть строчным — `box-relay`
(его менять нельзя, иначе HA создаст новое устройство). Отображаемое имя
`BOX_RELAY` задаётся через `friendly_name`.

## Файлы

- `lib/BOX_RELAY.yaml` — полный конфиг платы Waveshare ESP32-S3-ETH-8DI-8RO
  (8 реле, 8 DI, RS485, Ethernet W5500). Основа — официальный сэмпл
  [devices.esphome.io](https://devices.esphome.io/devices/waveshare-esp32-s3-eth-8di-8ro/),
  отличия перечислены ниже. Ключи — через `!secret` (значения вне git).

## Отличия от официального сэмпла (осознанные, не удалять)

- `restore_mode: RESTORE_DEFAULT_OFF` у всех реле и русские имена/иконки —
  реле помнят состояние при отключении питания (в сэмпле реле сбрасываются).
- Wi-Fi резерв: `network: priority: [ethernet, wifi]` + `wifi:`/`captive_portal`
  (сэмпл Wi-Fi закомментировал; плата живёт на Wi-Fi, патчкорд не подключён).
- `board: esp32-s3-devkitc-1` без `flash_size` — смена board/flash_size меняет
  таблицу разделов и ломает OTA (сэмпл сам допускает devkitc-1 в комментарии).
- `logger: hardware_uart: USB_SERIAL_JTAG` — логи в нативный USB-консоль.
- DI-входы: русские имена, device_class (door/moisture/safety), фильтры
  50/100/10 мс под реальные контакты; RS485 9600 8N1 — под наш датчик почвы
  (в сэмпле 38400/8E1 под реле Waveshare).
- pca9554 id `relay_expander` (внутренний id, на него ссылаются реле).

Добавлено из сэмпла: rtttl-пищалка + api-действие `rtttl_play`, web_server
(порт 80), ethernet_info (IP/DNS/MAC), status binary_sensor, полный RTC
(homeassistant_time → write_time, on_boot read_time), restart по кнопке BOOT.

## Расписание реле (часы платы)

У каждого реле по 3 config-сущности в HA: «— Включение» и «— Выключение»
(пикеры времени) и «— Режим» (Ручной / По расписанию). Времена и режим
хранятся во flash платы — переживают отключение питания. Планировщик —
ежеминутный `on_time` на `homeassistant_time`: сверяет часы платы (синхрон из
HA + RTC PCF85063 при загрузке) с временами и переключает реле; работает даже
когда HA недоступен. Окно «выключение раньше включения» — через полночь
(например, обогрев 22:00–06:00). «На N минут» = выключение на N минут позже
включения (насос 09:00–09:03). Пока «Режим = Ручной», расписание реле не
трогает; для разового ручного включения переключайте режим.
- `box-relay.yaml` — обёртка: имя `box-relay`, секреты, `packages` с
  github. Её текст копируется в аддон ESPHome Device Builder.
- `BOX_IO.yaml` — узел датчиков (ESP32 DevKit, Wi-Fi), локальная сборка
  с `secrets.yaml`.
- `secrets.yaml` — не в git. Имена: `box_relay__encryption_key`,
  `box_relay__ota_password`, `box_relay__ap_password`, `wifi_ssid`,
  `wifi_password`, `box_io_api_key`, `box_io_ota`.

## Обновление прошивки платы (основной путь)

1. Правишь `lib/BOX_RELAY.yaml` локально.
2. `git commit` + `git push`.
3. HA → Настройки → Дополнения → ESPHome Device Builder → `box-relay` →
   Install → Wirelessly. Обёртка тянет свежий коммит из github
   (`refresh: 0s` — кэш не мешает).

Для сборки в аддоне его `secrets.yaml` (`/config/esphome/secrets.yaml` на HA)
должен содержать те же имена: `box_relay__encryption_key`,
`box_relay__ota_password`, `box_relay__ap_password`, `wifi_ssid`,
`wifi_password`; api-ключ обязан совпадать с ключом текущего устройства,
иначе HA-интеграция не подключится.

Сеть платы: Ethernet (W5500) приоритетен, Wi-Fi — резерв
(`network: priority: [ethernet, wifi]`, ESP32-only фича ESPHome 2026.7+);
при обрыве кабеля устройство не теряется.

## Первый флеш новой платы (USB)

Локальная сборка (Docker):

```bash
./build.sh              # соберёт обёртку box-relay → .pio/build/box-relay/firmware.factory.bin
./build.sh BOX_IO       # узел датчиков (нужны wifi_* и box_io_* в secrets.yaml)
```

Заливка через браузер: [web.esphome.io](https://web.esphome.io) → Connect →
порт платы → Install → `firmware.factory.bin`.

Плата не входит в загрузчик сама → зажми BOOT, щёлкни RST, отпусти BOOT,
повтори upload. Порт — `/dev/ttyACM0` или `/dev/ttyUSB0` на сервере.

## Смоук-тест после прошивки

В логах (`docker compose run --rm esphome logs box-relay.yaml --device box-relay.local`
или Live Log в аддоне):

- I2C scan: адреса `0x20` (TCA9554, расширитель реле) и `0x51` (RTC PCF85063)
- Ethernet: `IP: ...` по DHCP
- API подключается к Home Assistant

Щелчки реле: включи CH1 в HA — услышь щелчок. DI: замкни DI1 на COM-клемму —
состояние дверцы меняется.

## Сеть

Плата на Ethernet (DHCP). Бронируй статический IP по MAC `94:a9:90:f2:61:84`
на роутере, иначе при простое адрес уплывает к другим устройствам и HA теряет
плату (инцидент 02.12.2026).

## Ограничения github

Если github.com недоступен из сети (DPI), сборка в аддоне упадёт на шаге
git clone — просто повтори Install; в крайнем случае перенеси репо на
codeberg/gitlab (esphome поддерживает `codeberg://`, `gitlab://`).
