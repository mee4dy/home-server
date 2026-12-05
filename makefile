.PHONY: vps-up vps-down vps-token home-up home-down home-restart home-status

# vps
vps-up:
	bash ./scripts/render-vps.sh
	bash ./scripts/vps-host-prep.sh
	docker compose -f docker-compose.vps.yml up -d --force-recreate

vps-down:
	docker compose -f docker-compose.vps.yml down || true
	bash ./scripts/cleanup-vps.sh

vps-token:
	@bash ./scripts/token.sh

# home
home-up:
	bash ./scripts/render-home.sh
	docker compose -f docker-compose.home.yml up -d --force-recreate

home-down:
	docker compose -f docker-compose.home.yml down || true
	bash ./scripts/cleanup-home.sh

home-restart:
	bash ./scripts/render-home.sh
	docker compose -f docker-compose.home.yml up -d --force-recreate

home-status:
	@bash ./scripts/status.sh
