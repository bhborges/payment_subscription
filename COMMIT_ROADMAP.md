# Commit Roadmap

Guia estruturado para implementar o sistema de faturamento do zero, organizado como issues com abordagem TDD-first. Cada issue representa uma unidade atômica de trabalho.

---

## Issue #1 — Project Scaffold

**Branch:** `feat/scaffold`

### Passo a passo

```bash
# 1. Criar o projeto Rails via Docker (sem precisar de Ruby/Rails local)
mkdir payment_subscription && cd payment_subscription

docker run --rm -v "$PWD":/app -w /app ruby:3.4.2-slim bash -c "
  apt-get update -qq && apt-get install --no-install-recommends -y build-essential libsqlite3-dev libyaml-dev git && \
  gem install rails -v '~> 7.2' --no-document && \
  rails new . \
    --skip-action-mailer \
    --skip-action-mailbox \
    --skip-action-text \
    --skip-active-storage \
    --skip-action-cable \
    --skip-hotwire \
    --skip-jbuilder \
    --skip-system-test \
    --database=sqlite3 \
    --force
"

# Corrigir permissões dos arquivos gerados (Docker roda como root)
sudo chown -R $(id -u):$(id -g) .

# 2. Inicializar o repositório e criar branch
git init
git checkout -b feat/scaffold

# 3. Adicionar as gems ao Gemfile
# No Gemfile, adicionar:
#
# gem "minitest", "~> 5.25"
#
# group :development, :test do
#   gem "rubocop", require: false
#   gem "rubocop-rails", require: false
#   gem "rubocop-minitest", require: false
# end
#
# group :test do
#   gem "simplecov", require: false
#   gem "shoulda-context"
# end

# 4. Criar .ruby-version
echo "ruby-3.4.2" > .ruby-version

# 5. Criar o Dockerfile
cat > Dockerfile << 'EOF'
FROM ruby:3.4.2-slim

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential libsqlite3-dev libyaml-dev git && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

WORKDIR /app

COPY Gemfile Gemfile.lock ./
RUN bundle install

COPY . .

RUN bin/rails db:prepare

EXPOSE 3000

CMD ["bin/rails", "server", "-b", "0.0.0.0"]
EOF

# 6. Criar o docker-compose.yml
cat > docker-compose.yml << 'EOF'
services:
  web:
    build: .
    ports:
      - "3000:3000"
    volumes:
      - .:/app
      - bundle_cache:/usr/local/bundle
    environment:
      - RAILS_ENV=development
    command: bash -c "bin/rails db:prepare && bin/rails server -b 0.0.0.0"

volumes:
  bundle_cache:
EOF

# A partir daqui, tudo roda via Docker.
# Rebuild para instalar as gems adicionadas ao Gemfile:
docker-compose build

# 7. Criar o Makefile
cat > Makefile << 'MAKEOF'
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
MAKEOF

# 8. Criar .rubocop.yml
cat > .rubocop.yml << 'EOF'
plugins:
  - rubocop-rails
  - rubocop-minitest

AllCops:
  TargetRubyVersion: 3.4
  NewCops: enable
  Exclude:
    - "db/schema.rb"
    - "db/migrate/*"
    - "bin/**/*"
    - "config/**/*"
    - "vendor/**/*"
    - "node_modules/**/*"
    - "Gemfile"
    - "Rakefile"

Style/Documentation:
  Enabled: false

Style/FrozenStringLiteralComment:
  Enabled: false

Metrics/BlockLength:
  Exclude:
    - "test/**/*"
    - "lib/tasks/**/*"

Metrics/MethodLength:
  Max: 20

Metrics/AbcSize:
  Max: 30

Metrics/ClassLength:
  Max: 150

Layout/LineLength:
  Max: 120

Rails/I18nLocaleTexts:
  Enabled: false

Minitest/MultipleAssertions:
  Max: 10

Rails/DynamicFindBy:
  AllowedMethods:
    - find_by_key
EOF

# 9. Configurar test_helper.rb com SimpleCov
cat > test/test_helper.rb << 'EOF'
require 'simplecov'
SimpleCov.start 'rails' do
  add_filter '/test/'
  add_filter '/config/'
  add_filter '/vendor/'
  enable_coverage :branch
end

ENV['RAILS_ENV'] ||= 'test'
require_relative '../config/environment'
require 'rails/test_help'
require 'minitest/mock'

module ActiveSupport
  class TestCase
    fixtures :all
  end
end
EOF

# 10. Configurar config/application.rb
# Dentro da classe Application, adicionar:
#
#   config.generators.system_tests = nil
#   config.i18n.default_locale = :"pt-BR"
#   config.i18n.available_locales = [:"pt-BR", :en]
#   config.i18n.fallbacks = true

# 11. Criar CI
mkdir -p .github/workflows

cat > .github/workflows/ci.yml << 'EOF'
name: CI

on:
  pull_request:
  push:
    branches: [main]

jobs:
  test:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up Ruby
        uses: ruby/setup-ruby@v1
        with:
          ruby-version: .ruby-version
          bundler-cache: true

      - name: Prepare database
        run: bin/rails db:prepare
        env:
          RAILS_ENV: test

      - name: Run tests
        run: bin/rails test
        env:
          RAILS_ENV: test

  lint:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up Ruby
        uses: ruby/setup-ruby@v1
        with:
          ruby-version: .ruby-version
          bundler-cache: true

      - name: Run RuboCop
        run: bundle exec rubocop
EOF

# 12. Build e validar
make setup    # deve buildar o Docker
make test     # 0 testes, 0 falhas
make lint     # 0 offenses

# 13. Commit
git add -A
git commit -m "feat: scaffold Rails 7.2 app with Docker, CI, and tooling

- Rails 7.2 with SQLite, Puma, Importmap
- Docker + Docker Compose for local development
- Makefile with common targets
- RuboCop and SimpleCov configured
- GitHub Actions CI with test and lint jobs"

git checkout main
git merge feat/scaffold
```

---

## Issue #2 — Customer Model

**Branch:** `feat/customer-model`

```bash
git checkout -b feat/customer-model
```

**TDD Flow:**

1. Escrever `test/models/customer_test.rb` primeiro (RED):
   - validates presence of name, email, payment_method, due_day, amount
   - validates email format and uniqueness
   - validates due_day between 1 and 28
   - validates amount > 0
   - scope `billable_on`
   - `payment_method_display_name` and `payment_method_badge_class`
   - `has_many :invoices, dependent: :destroy`
2. Criar fixtures em `test/fixtures/customers.yml`
3. `make test` → all RED
4. Criar migration:

```bash
docker-compose run --rm web bin/rails generate migration CreateCustomers name:string email:string payment_method:string due_day:integer amount:decimal
```

5. Implementar `app/models/customer.rb` com validações, scope e custom validation
6. `make test` → all GREEN
7. `make lint` → 0 offenses

**Commit:**

```
feat: add Customer model with validations and scopes

- Migration with name, email, payment_method, due_day, amount
- Validates presence, format, uniqueness, range
- Scope billable_on(day) for billing queries
- Custom validation for payment method
```

---

## Issue #3 — Invoice Model

**Branch:** `feat/invoice-model`

```bash
git checkout -b feat/invoice-model
```

**TDD Flow:**

1. Escrever `test/models/invoice_test.rb` primeiro (RED):
   - validates presence of customer, reference_month, amount
   - validates reference_month format (YYYY-MM)
   - validates uniqueness of reference_month per customer (idempotency)
   - validates amount > 0
   - enum status: pending, processing, paid, failed
   - scopes `for_month`, `paid`, `failed`
2. Criar fixtures em `test/fixtures/invoices.yml`
3. `make test` → all RED
4. Criar migration com unique index:

```bash
docker-compose run --rm web bin/rails generate migration CreateInvoices customer:references reference_month:string amount:decimal status:integer paid_at:datetime error_message:string
```

Editar a migration para adicionar: `add_index :invoices, [:customer_id, :reference_month], unique: true`

5. Implementar `app/models/invoice.rb`
6. `make test` → all GREEN

**Commit:**

```
feat: add Invoice model with idempotency constraint

- Migration with unique index on [customer_id, reference_month]
- Enum status: pending, processing, paid, failed
- Validates reference_month format YYYY-MM
```

---

## Issue #4 — Payment Methods (Strategy Pattern)

**Branch:** `feat/payment-methods`

```bash
git checkout -b feat/payment-methods
```

**TDD Flow:**

1. Criar estrutura:

```bash
mkdir -p app/services/payment_methods
mkdir -p test/services/payment_methods
```

2. Escrever testes primeiro (RED):
   - `test/services/payment_methods/base_test.rb` → registry, discovery, NotImplementedError, badge_class
   - `test/services/payment_methods/bank_slip_test.rb` → key, display_name, badge_class, charge
   - `test/services/payment_methods/credit_card_test.rb`
   - `test/services/payment_methods/pix_test.rb`
   - `test/services/payment_methods/deposit_test.rb`
3. `make test` → all RED
4. Implementar:
   - `app/services/payment_methods/base.rb` → registry com `Dir[]` + `descendants`
   - `app/services/payment_methods/bank_slip.rb`
   - `app/services/payment_methods/credit_card.rb`
   - `app/services/payment_methods/pix.rb`
   - `app/services/payment_methods/deposit.rb`
5. `make test` → all GREEN

**Commit:**

```
feat: implement Strategy Pattern for payment methods

- PaymentMethods::Base with dynamic discovery via Dir[] + descendants
- Bank Slip, Credit Card, PIX, Bank Deposit strategies
- Each strategy implements display_name, badge_class, and charge
```

---

## Issue #5 — Billing Processors

**Branch:** `feat/billing-processors`

```bash
git checkout -b feat/billing-processors
```

**TDD Flow:**

1. Criar estrutura:

```bash
mkdir -p app/services/billing
mkdir -p test/services/billing
```

2. Escrever testes primeiro (RED):
   - `test/services/billing/daily_processor_test.rb` → processes, creates invoice, idempotency, failures, exceptions
   - `test/services/billing/retry_processor_test.rb` → retries, failures, clears error, exceptions
3. `make test` → all RED
4. Implementar:
   - `app/services/billing/daily_processor.rb`
   - `app/services/billing/retry_processor.rb`
5. `make test` → all GREEN

**Commit:**

```
feat: add daily billing and retry processors

- DailyProcessor: finds customers by due_day, checks idempotency, charges
- RetryProcessor: reprocesses all failed invoices
- Error handling with status tracking
```

---

## Issue #6 — Controllers and Views

**Branch:** `feat/controllers-views`

```bash
git checkout -b feat/controllers-views
```

**TDD Flow:**

1. Escrever testes de controller primeiro (RED):
   - `test/controllers/dashboard_controller_test.rb`
   - `test/controllers/customers_controller_test.rb` → full CRUD
   - `test/controllers/invoices_controller_test.rb`
   - `test/controllers/billing_controller_test.rb`
2. `make test` → all RED
3. Implementar controllers:
   - `app/controllers/dashboard_controller.rb`
   - `app/controllers/customers_controller.rb`
   - `app/controllers/invoices_controller.rb`
   - `app/controllers/billing_controller.rb`
4. Criar views com Bootstrap 5 (via CDN no layout)
5. Configurar routes em `config/routes.rb`
6. Criar seeds em `db/seeds.rb`
7. `make test` → all GREEN

**Commit:**

```
feat: add controllers, views, and routes for all resources

- Dashboard with statistics cards
- Customer CRUD with form validation
- Invoice listing with status filter
- Billing page with run/retry actions
- Bootstrap 5 responsive layout
```

---

## Issue #7 — Rake Tasks

**Branch:** `feat/rake-tasks`

```bash
git checkout -b feat/rake-tasks
```

1. Criar `lib/tasks/billing.rake` com `billing:daily` e `billing:retry_failed`
2. Adicionar targets `billing` e `retry` ao Makefile
3. Testar: `make billing` e `make retry`

**Commit:**

```
feat: add rake tasks for billing operations

- billing:daily — processes billing for customers with due date today
- billing:retry_failed — retries all failed invoices
- Accepts DATE env var for date override
```

---

## Issue #8 — i18n (English + pt-BR)

**Branch:** `feat/i18n`

```bash
git checkout -b feat/i18n
```

1. Criar `config/locales/en.yml` com todas as chaves
2. Criar `config/locales/pt-BR.yml` com traduções em Português
3. Configurar `config/application.rb` com `default_locale = :"pt-BR"`
4. Atualizar models para usar chaves i18n (`:invalid_method`, `:taken`)
5. Atualizar controllers para usar `t()` nas flash messages
6. Atualizar views para usar `t()` em labels e textos
7. Atualizar payment methods para usar `I18n.t()` em display names e messages
8. Atualizar rake tasks para usar `I18n.t()`
9. Atualizar assertions nos testes para usar `I18n.t()` em vez de strings hardcoded
10. `make test` → all GREEN, `make lint` → 0 offenses

**Commit:**

```
feat: add i18n support with pt-BR as default locale

- All user-facing text internationalized via i18n
- config/locales/en.yml and config/locales/pt-BR.yml
- Default locale: pt-BR, fallback: en
- Models, controllers, views, services, rake tasks updated
- Test assertions use I18n.t() for l`ocale independence
```

---

## Issue #9 — Authentication (Devise)

**Branch:** `feat/devise-auth`

```bash
git checkout -b feat/devise-auth
```

1. Adicionar `gem 'devise'` ao Gemfile e `docker-compose build`
2. `docker-compose run --rm web bin/rails generate devise:install`
3. `docker-compose run --rm web bin/rails generate devise User`
4. Editar `config/initializers/devise.rb` (stretches=1 em test, navigational_formats, sign_out_via)
5. Adicionar `before_action :authenticate_user!` no `ApplicationController`
6. Adicionar `devise_for :users` no `config/routes.rb`
7. Criar view de login estilizada `app/views/devise/sessions/new.html.erb`
8. Criar `app/views/devise/shared/_links.html.erb` com i18n
9. Adicionar traduções do Devise em `pt-BR.yml` e `en.yml` (sessions, failure, passwords, shared)
10. Criar fixture `test/fixtures/users.yml` com senha encriptada
11. Adicionar `sign_in users(:admin)` no `setup` de todos os testes de integração
12. Adicionar helper do Devise no `test_helper.rb`:

```ruby
module ActionDispatch
  class IntegrationTest
    include Devise::Test::IntegrationHelpers
  end
end
```

13. Atualizar `db/seeds.rb` com usuário admin
14. `make test` → all GREEN

**Commit:**

```
feat: add Devise authentication with i18n

- User model with database_authenticatable, recoverable, rememberable, validatable
- Login page with Bootstrap styling
- All routes require authentication
- Devise translations for pt-BR and en
- Default user: admin@billing.com / password
```

---

## Issue #10 — UI Enhancement (SB Admin-style)

**Branch:** `feat/ui-enhancement`

```bash
git checkout -b feat/ui-enhancement
```

1. Substituir navbar por sidebar + topbar layout
2. Criar `app/views/shared/_sidebar.html.erb` com links de navegação e active state
3. Criar `app/views/shared/_topbar.html.erb` com info do usuário e sign-out
4. Atualizar `app/views/layouts/application.html.erb`: sidebar quando autenticado, container simples quando não
5. Adicionar CSS customizado em `app/assets/stylesheets/application.css` (card shadows, table styling, sidebar hover)
6. Login page mantém layout centralizado (card)

**Commit:**

```
feat: enhance UI with SB Admin-inspired sidebar layout

- Sidebar navigation with active state
- Top bar with user info and sign-out
- Card shadows, uppercase table headers, hover effects
- Clean, professional admin interface
```

---

## Issue #11 — README and Documentation

**Branch:** `docs/readme`

```bash
git checkout -b docs/readme
```

1. Escrever README completo: stack, features, quick start, commands, architecture, tests
2. Criar ARCHITECTURE.md com diagramas Mermaid

**Commit:**

```
docs: add comprehensive README with architecture overview

- Stack, features, quick start, available commands
- Strategy Pattern explanation with extension example
- Model relationships and billing flow
- Test coverage and CI information
```

---

## Summary

| Issue | Branch                    | Tests      | Description                  |
| ----- | ------------------------- | ---------- | ---------------------------- |
| #1    | `feat/scaffold`           | 0          | Rails + Docker + CI          |
| #2    | `feat/customer-model`     | ~16        | Customer model + validations |
| #3    | `feat/invoice-model`      | ~13        | Invoice model + idempotency  |
| #4    | `feat/payment-methods`    | ~24        | Strategy Pattern             |
| #5    | `feat/billing-processors` | ~14        | Daily + Retry processors     |
| #6    | `feat/controllers-views`  | ~20        | CRUD + views + routes        |
| #7    | `feat/rake-tasks`         | —          | CLI billing commands         |
| #8    | `feat/i18n`               | update all | Internationalization         |
| #9    | `feat/devise-auth`        | update all | Authentication               |
| #10   | `feat/ui-enhancement`     | —          | SB Admin layout              |
| #11   | `docs/readme`             | —          | Documentation                |

**TDD discipline:** For issues #2-#6, always write tests first (RED), implement code (GREEN), then refactor and lint.
