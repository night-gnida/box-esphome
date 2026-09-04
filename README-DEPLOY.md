# Деплой прошивки Grow-Meter / grow-relay

Сборка идёт на сервере в Docker (esphome/esphome), на Windows-машине ничего собирать не нужно.

## Файлы

- `grow-relay.yaml` — прошивка Waveshare ESP32-S3-ETH-8DI-8RO (реле/DI/RS485), Ethernet, без Wi-Fi
- `grow-io.yaml` — узел датчиков Grow-Meter (ESP32 DevKit, Wi-Fi) — secrets `wifi_*` заполнить перед сборкой
- `secrets.yaml` — ключи API/OTA (уникальные, не коммитить в публичные репо)
- `build.sh` — валидация + сборка + подсказки команд прошивки

## 1. Забросить папку на сервер

Из Windows (Git Bash), подставив свой сервер:

```bash
rsync -av --progress "/d/MY Trash/programing/growbox/esphome/" user@server:~/grow-esphome/
```

или scp:

```bash
scp -r "/d/MY Trash/programing/growbox/esphome" user@server:~/grow-esphome
```

## 2. Собрать

```bash
ssh user@server
cd ~/grow-esphome
chmod +x build.sh
./build.sh              # соберёт grow-relay
./build.sh grow-io      # соберёт узел датчиков (после заполнения wifi_* в secrets.yaml)
```

Первая сборка качает тулчейн (~1 ГБ, 5–15 минут), дальше — секунды.

Артефакт: `.pio/build/grow-relay/firmware.factory.bin`

## 3. Прошить плату

Вариант А — **с сервера по USB** (плата воткнута в сервер):

```bash
docker compose run --rm esphome upload grow-relay.yaml --device /dev/ttyACM0
```

Порт может быть `/dev/ttyUSB0` — смотри `dmesg | tail` после подключения.
Плата не входит в загрузчик сама → зажми BOOT, щёлкни RST/NRST, отпусти BOOT, повтори upload.

Вариант Б — **с Windows-машины через браузер** (если сервер без USB-доступа к плате):

1. Скопируй factory.bin с сервера: `scp user@server:~/grow-esphome/.pio/build/grow-relay/firmware.factory.bin .`
2. Открой [web.esphome.io](https://web.esphome.io) в Chrome/Edge, Connect → выбрать порт платы → Install → выбрать скачанный `.factory.bin`.

## 4. После первого флеша — всё по сети

Плата поднимет Ethernet (DHCP). На сервере:

```bash
docker compose run --rm esphome logs grow-relay.yaml --device grow-relay.local
docker compose run --rm esphome upload grow-relay.yaml --device grow-relay.local
```

Правки конфига: правишь YAML → rsync на сервер → `./build.sh` → upload. Никакого USB больше не нужно.

## Смоук-тест после прошивки

В логах должно появиться:

- `I2C scan`: адреса `0x20` (TCA9554, расширитель реле) и `0x51` (RTC PCF85063)
- Ethernet: `IP: ...` по DHCP
- API-ключ принимается Home Assistant (когда добавишь устройство в HA — интеграция ESPHome, ключ уже в secrets)

Щелчки реле: в HA/через API включи CH1 — услышь щелчок. DI: замкни DI1 на COM-клемму — состояние дверцы меняется.
