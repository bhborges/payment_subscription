# Billing System

A subscription billing system built with Ruby on Rails, implementing extensible payment methods via the Strategy Pattern.

## Stack

- **Ruby** 3.4.2
- **Rails** 7.2
- **SQLite3**
- **Devise** (authentication)
- **Bootstrap 5.3** (SB Admin-inspired layout)
- **Minitest** + **SimpleCov** (95%+ coverage)
- **RuboCop** (linting)
- **Docker** + **Docker Compose**
- **GitHub Actions** (CI)

## Features

- Customer management (CRUD)
- Multiple payment methods: Bank Slip, Credit Card, PIX, Bank Deposit
- Strategy Pattern with dynamic discovery — add new methods by creating one file
- Daily billing processor with idempotency (unique index on `[customer_id, reference_month]`)
- Retry processor for failed invoices
- Dashboard with statistics
- i18n support (default: pt-BR, available: en)
- Authentication with Devise
- Responsive sidebar layout

## Quick Start

```bash
# Build and setup
make setup

# Run the application
make up

# Open in browser
open http://localhost:3000
```

**Default credentials:** `admin@billing.com` / `password`

## Commands

| Command                                            | Description                                     |
| -------------------------------------------------- | ----------------------------------------------- |
| `make setup`                                       | Build Docker image, prepare database, seed data |
| `make up`                                          | Start the application                           |
| `make down`                                        | Stop the application                            |
| `make test`                                        | Run all tests                                   |
| `make test TEST_FILE=test/models/customer_test.rb` | Run specific test file                          |
| `make lint`                                        | Run RuboCop                                     |
| `make lint-fix`                                    | Auto-fix RuboCop offenses                       |
| `make console`                                     | Open Rails console                              |
| `make billing`                                     | Run daily billing via rake task                 |
| `make retry`                                       | Retry failed invoices via rake task             |
| `make seed`                                        | Seed sample data                                |

## Architecture

### Strategy Pattern — Payment Methods

Each payment method is a class under `app/services/payment_methods/` that extends `PaymentMethods::Base`:

```
app/services/payment_methods/
├── base.rb          # Registry + interface
├── bank_slip.rb     # Bank Slip (Boleto)
├── credit_card.rb   # Credit Card
├── deposit.rb       # Bank Deposit
└── pix.rb           # PIX
```

**Adding a new payment method:** create a single file, e.g. `app/services/payment_methods/crypto.rb`:

```ruby
module PaymentMethods
  class Crypto < Base
    def self.display_name
      I18n.t('payment_methods.crypto')
    end

    def self.charge(customer, amount)
      message = I18n.t('payment_messages.crypto_charged')
      Rails.logger.info("#{message} for #{customer.name} - #{format('%.2f', amount)}")
      { success: true, message: message }
    end
  end
end
```

Add the corresponding i18n keys in `config/locales/en.yml` and `config/locales/pt-BR.yml`, and it's immediately available — no registration needed.

### Models

- **Customer** — name, email, payment_method, due_day (1-28), amount
- **Invoice** — customer_id, reference_month (YYYY-MM), amount, status (pending/processing/paid/failed), paid_at, error_message
- **User** — Devise authentication (email/password)

### Billing Flow

1. `Billing::DailyProcessor` finds customers with `due_day == today`
2. Checks idempotency (skips if invoice exists for the month)
3. Creates invoice with status `:processing`
4. Calls the payment method's `charge` method via Strategy Pattern
5. Updates invoice to `:paid` or `:failed`

`Billing::RetryProcessor` reprocesses all failed invoices.

### i18n

All user-facing text is internationalized. Code is written in English; translations live in:

- `config/locales/en.yml` — English
- `config/locales/pt-BR.yml` — Portuguese (default)

## Tests

```bash
make test
```

87+ tests with 95%+ line coverage. Tests cover:

- Model validations and scopes
- All payment method strategies
- Daily billing processor (success, failure, idempotency, exceptions)
- Retry processor (success, failure, exceptions)
- All controller actions (CRUD, billing operations)

## Project Structure

```
app/
├── controllers/        # Dashboard, Customers, Invoices, Billing
├── models/             # Customer, Invoice, User
├── services/
│   ├── billing/        # DailyProcessor, RetryProcessor
│   └── payment_methods/# Base + 4 concrete strategies
└── views/              # Bootstrap 5 sidebar layout with i18n
config/
├── locales/            # en.yml, pt-BR.yml
└── routes.rb           # RESTful routes + Devise
test/                   # Minitest + fixtures
```

## CI

GitHub Actions runs on every push/PR:

- **test** — `bin/rails test`
- **lint** — `bundle exec rubocop`
