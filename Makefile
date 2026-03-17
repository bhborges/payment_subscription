.PHONY: setup test lint lint-fix up down console billing retry seed

setup:
	docker-compose build
	docker-compose run --rm web bin/rails db:prepare
	docker-compose run --rm web bin/rails db:seed

test:
ifdef TEST_FILE
	docker-compose run --rm -e RAILS_ENV=test web bash -c "bin/rails db:prepare && bin/rails test $(TEST_FILE)"
else
	docker-compose run --rm -e RAILS_ENV=test web bash -c "bin/rails db:prepare && bin/rails test"
endif

lint:
	docker-compose run --rm web bundle exec rubocop

lint-fix:
	docker-compose run --rm web bundle exec rubocop -A

up:
	docker-compose up

down:
	docker-compose down

console:
	docker-compose run --rm web bin/rails console

billing:
	docker-compose run --rm web bin/rails billing:daily

retry:
	docker-compose run --rm web bin/rails billing:retry_failed

seed:
	docker-compose run --rm web bin/rails db:seed
