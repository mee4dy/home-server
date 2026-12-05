# Home Server Tunnel

Проброс TCP/UDP портов с VPS на home без белого IP.

## 1. VPS

Нужны Docker и Docker Compose.

```bash
make vps-up
```

Скопируйте токен из вывода (повторно: `make vps-token`).

На firewall откройте служебный порт (`7000/tcp` по умолчанию) и все порты из `PORTS`.

## 2. Home

Нужны Docker и Docker Compose.

```bash
cp .env.example .env
```

```env
SERVER_HOST=1.2.3.4
SERVER_PORT=7000
PORTS=80,443,8080:80,21116/udp
TUNNEL_TOKEN=...
```

Порты:
- `80` — TCP `80 -> 80`
- `8080:80` — TCP `8080 -> 80`
- `21116/udp` — UDP
- `21116/tcp,21116/udp` — оба протокола

```bash
make home-up
make home-status
```

## Команды

| Команда | Где | Что делает |
|---|---|---|
| `make vps-up` | vps | Запуск, выдает токен для подключения home |
| `make vps-down` | vps | Остановка |
| `make vps-token` | vps | Показать токен |
| `make vps-uninstall` | vps | Полная очистка |
| `make home-up` | home | Запуск |
| `make home-down` | home | Остановка |
| `make home-restart` | home | Перезапуск |
| `make home-status` | home | Статус |
