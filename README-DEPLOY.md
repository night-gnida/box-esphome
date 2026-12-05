# Деплой прошивки BOX_RELAY (grow-relay)

Репозиторий публичный: аддон ESPHome Device Builder в Home Assistant тянет
конфиг напрямую отсюда через `packages` (github). Вся логика прошивки — в
`grow-relay.yaml`, в аддоне лежит только тонкая обёртка `box-relay.yaml`
(её текст — в этом же репо, файл `box-relay.yaml`).

## Файлы

- `grow-relay.yaml` — полный конфиг платы Waveshare ESP32-S3-ETH-8DI-8RO
  (8 реле, 8 DI, RS485, Ethernet W5500, без Wi-Fi). Это remote-пакет:
  `!secret` внутри запрещён, ключи api/ota приходят через substitutions.
- `box-relay.yaml` — обёртка: имя `box-relay` (должно совпадать с устройством
  в HA, иначе интеграция создаст новое устройство), секреты, `packages` с
  `github://night-gnida/box-esphome`.
- `grow-io.yaml` — узел датчиков Grow-Meter (ESP32 DevKit, Wi-Fi), локальная
  сборка с `secrets.yaml`.
- `secrets.yaml` — не в git. Имена: `grow_relay_api_key`, `grow_relay_ota`,
  `wifi_*`, `grow_io_*`.

## Обновление прошивки платы (основной путь)

1. Правишь `grow-relay.yaml` локально.
2. `git commit` + `git push`.
3. HA → Настройки → Дополнения → ESPHome Device Builder → `box-relay` →
   Install → Wirelessly. Обёртка тянет свежий коммит из github
   (`refresh: 0s` — кэш не мешает).

Для сборки в аддоне его `secrets.yaml` (`/config/esphome/secrets.yaml` на HA)
должен содержать те же `grow_relay_api_key` и `grow_relay_ota`; api-ключ обязан
совпадать с ключом текущего устройства, иначе HA-интеграция не подключится.

## Первый флеш новой платы (USB)

Локальная сборка (Docker):

```bash
./build.sh              # соберёт обёртку box-relay → .pio/build/box-relay/firmware.factory.bin
./build.sh grow-io      # узел датчиков (нужны wifi_* в secrets.yaml)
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
