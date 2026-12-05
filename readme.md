# Home Server Tunnel

Проброс TCP/UDP портов с VPS на home без белого IP.
Реальный IP клиента сохраняется.

## 1. VPS

```bash
cp .env.vps.example .env
```

```env
SERVER_PORT=51820
PORTS=80,443,8080:80,21116/udp
```

```bash
make vps-up
```

Скопируйте токен (повторно: `make vps-token`).

Firewall: `51820/udp` + порты из `PORTS`.

## 2. Home

```bash
cp .env.home.example .env
```

```env
SERVER_HOST=1.2.3.4
SERVER_PORT=51820
TUNNEL_TOKEN=...
```

```bash
make home-up
make home-status
```

Сервисы на home слушают `0.0.0.0` (не только `127.0.0.1`).

## Порты (только на VPS)

- `80` — TCP `80 -> 80`
- `8080:80` — TCP `8080 -> 80`
- `21116/udp` — UDP
- `21116/tcp,21116/udp` — оба протокола

## Команды

| Команда | Где | Что делает |
|---|---|---|
| `make vps-up` | vps | Запуск, выдает токен для home |
| `make vps-down` | vps | Остановка |
| `make vps-token` | vps | Показать токен |
| `make vps-uninstall` | vps | Полная очистка |
| `make home-up` | home | Запуск |
| `make home-down` | home | Остановка |
| `make home-restart` | home | Перезапуск |
| `make home-status` | home | Статус |
