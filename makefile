.PHONY: vps-up vps-down vps-token vps-uninstall home-up home-down home-restart home-status

# vps
vps-up:
	bash ./scripts/render-vps.sh
	sysctl -w net.ipv4.ip_forward=1
	docker compose -f docker-compose.vps.yml up -d --force-recreate

vps-down:
	docker compose -f docker-compose.vps.yml down

vps-token:
	@bash ./scripts/token.sh

vps-uninstall:
	@bash ./scripts/uninstall.sh

# home
home-up:
	bash ./scripts/render-home.sh
	docker compose -f docker-compose.home.yml up -d --force-recreate

home-down:
	docker compose -f docker-compose.home.yml down

home-restart:
	bash ./scripts/render-home.sh
	docker compose -f docker-compose.home.yml up -d --force-recreate

home-status:
	@bash ./scripts/status.sh
