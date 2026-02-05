.PHONY: up down setup test-order test-customer logs

up:
	docker compose up --build

down:
	docker compose down --remove-orphans

setup:
	docker compose run --rm order-service bash -lc "bundle exec rails db:prepare"
	docker compose run --rm customer-service bash -lc "bundle exec rails db:prepare && bundle exec rails db:seed"

test-order:
	docker compose run --rm -e RAILS_ENV=test order-service bash -lc "bundle exec rails db:prepare && bundle exec rspec"

test-customer:
	docker compose run --rm -e RAILS_ENV=test customer-service bash -lc "bundle exec rails db:prepare && bundle exec rspec"

logs:
	docker compose logs -f --tail=200
