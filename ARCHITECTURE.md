# Arquitetura do Sistema de Faturamento

## Visão Geral

Sistema de faturamento recorrente desenvolvido em Ruby on Rails para gerenciar cobranças mensais de clientes com suporte a múltiplos meios de pagamento.

O princípio central da arquitetura é a **extensibilidade**: novos meios de pagamento podem ser adicionados ou removidos apenas criando ou excluindo uma classe, sem alterar nenhum código existente.

---

## Stack Tecnológica

| Camada         | Tecnologia        |
| -------------- | ----------------- |
| Linguagem      | Ruby 3.4.2        |
| Framework      | Rails 7.2         |
| Banco de Dados | SQLite            |
| Testes         | Minitest          |
| Cobertura      | SimpleCov         |
| Linter         | RuboCop           |
| Front-end      | ERB + Bootstrap 5 |
| Container      | Docker + Compose  |
| CI             | GitHub Actions    |

---

## Modelagem de Dados

```mermaid
erDiagram
    CUSTOMER {
        integer id PK
        string name
        string email UK
        string payment_method
        integer due_day
        decimal amount
        datetime created_at
        datetime updated_at
    }

    INVOICE {
        integer id PK
        integer customer_id FK
        string reference_month
        decimal amount
        integer status
        datetime paid_at
        text error_message
        datetime created_at
        datetime updated_at
    }

    CUSTOMER ||--o{ INVOICE : "has many"
```

### Customer

Representa o cliente com sua forma de pagamento escolhida, dia de vencimento e valor mensal. O campo `payment_method` armazena a chave do método (ex: `bank_slip`, `credit_card`, `pix`, `deposit`).

### Invoice

Representa uma fatura mensal. Possui constraint de unicidade em `(customer_id, reference_month)` garantindo idempotência — o mesmo cliente nunca é faturado duas vezes no mesmo mês.

**Status possíveis:** `pending` → `processing` → `paid` ou `failed`

---

## Arquitetura de Meios de Pagamento

O sistema utiliza o **Strategy Pattern** combinado com descoberta dinâmica via herança Ruby (`Class#descendants`).

```mermaid
classDiagram
    class Base {
        +available_methods()$ Array
        +find_by_key(key)$ Class
        +options_for_select()$ Array
        +key()$ String
        +display_name()$ String
        +charge(customer, amount)$ Hash
    }

    class BankSlip {
        +display_name()$ String
        +charge(customer, amount)$ Hash
    }

    class CreditCard {
        +display_name()$ String
        +charge(customer, amount)$ Hash
    }

    class Pix {
        +display_name()$ String
        +charge(customer, amount)$ Hash
    }

    class Deposit {
        +display_name()$ String
        +charge(customer, amount)$ Hash
    }

    Base <|-- BankSlip
    Base <|-- CreditCard
    Base <|-- Pix
    Base <|-- Deposit
```

### Como adicionar um novo meio de pagamento

Basta criar um arquivo em `app/services/payment_methods/`:

```ruby
module PaymentMethods
  class NovoPagamento < Base
    def self.display_name
      'Novo Pagamento'
    end

    def self.charge(customer, amount)
      Rails.logger.info("Cobrança via novo método para #{customer.name}")
      { success: true, message: 'Novo pagamento processado' }
    end
  end
end
```

Nenhum outro arquivo precisa ser alterado. O novo método aparecerá automaticamente:

- No formulário de cadastro de clientes
- No processo de faturamento
- No processo de retry

### Como funciona a descoberta dinâmica

1. `PaymentMethods::Base.ensure_all_loaded!` carrega todos os arquivos `.rb` do diretório
2. `Class#descendants` retorna todas as subclasses registradas
3. Nenhum registro manual, switch/case ou configuração é necessário

---

## Fluxo de Faturamento Diário

```mermaid
sequenceDiagram
    participant Rake as rake billing:daily
    participant DP as Billing::DailyProcessor
    participant DB as Database
    participant PM as PaymentMethods::*

    Rake->>DP: call(date)
    DP->>DB: Customer.billable_on(day)
    DB-->>DP: customers

    loop Para cada customer
        DP->>DB: invoice existe para o mês?
        alt Já existe
            DP-->>DP: skip (idempotência)
        else Não existe
            DP->>DB: criar Invoice (processing)
            DP->>PM: charge(customer, amount)
            alt Sucesso
                PM-->>DP: {success: true}
                DP->>DB: Invoice → paid
            else Falha
                PM-->>DP: {success: false}
                DP->>DB: Invoice → failed
            end
        end
    end

    DP-->>Rake: resultados
```

---

## Fluxo de Retry Automático

```mermaid
sequenceDiagram
    participant Rake as rake billing:retry_failed
    participant RP as Billing::RetryProcessor
    participant DB as Database
    participant PM as PaymentMethods::*

    Rake->>RP: call()
    RP->>DB: Invoice.failed
    DB-->>RP: invoices com falha

    loop Para cada invoice
        RP->>DB: Invoice → processing
        RP->>PM: charge(customer, amount)
        alt Sucesso
            PM-->>RP: {success: true}
            RP->>DB: Invoice → paid
        else Falha
            PM-->>RP: {success: false}
            RP->>DB: Invoice → failed (novo erro)
        end
    end

    RP-->>Rake: resultados
```

---

## Estrutura do Projeto

```
app/
├── controllers/
│   ├── application_controller.rb
│   ├── billing_controller.rb
│   ├── customers_controller.rb
│   ├── dashboard_controller.rb
│   └── invoices_controller.rb
├── models/
│   ├── customer.rb
│   └── invoice.rb
├── services/
│   ├── billing/
│   │   ├── daily_processor.rb
│   │   └── retry_processor.rb
│   └── payment_methods/
│       ├── base.rb          ← Strategy base + discovery
│       ├── bank_slip.rb     ← Plugável
│       ├── credit_card.rb   ← Plugável
│       ├── deposit.rb       ← Plugável
│       └── pix.rb           ← Plugável
└── views/
    ├── billing/
    ├── customers/
    ├── dashboard/
    ├── invoices/
    ├── layouts/
    └── shared/

test/
├── controllers/
├── fixtures/
├── models/
└── services/
    ├── billing/
    └── payment_methods/
```

---

## Princípios Aplicados

| Princípio                         | Aplicação                                             |
| --------------------------------- | ----------------------------------------------------- |
| **Open/Closed**                   | Novos meios de pagamento sem alterar código existente |
| **Single Responsibility**         | Cada service tem uma única responsabilidade           |
| **Strategy Pattern**              | `PaymentMethods::Base` e subclasses                   |
| **Idempotência**                  | Constraint único `(customer_id, reference_month)`     |
| **Convention over Configuration** | Descoberta automática via herança                     |

---

## Garantias do Sistema

- **Não-duplicidade**: Índice único no banco garante que o mesmo cliente não será faturado duas vezes no mesmo mês
- **Tratamento de erros**: Exceções são capturadas, logadas e a invoice fica com status `failed`
- **Retry automático**: Rake task `billing:retry_failed` reprocessa todas as invoices com falha
- **Extensibilidade**: Adicionar/remover meios de pagamento = adicionar/remover um arquivo

---

## Como Executar

```bash
# Com Docker (recomendado)
make setup    # Build + migrate + seed
make up       # Iniciar servidor em http://localhost:3000
make test     # Executar testes
make lint     # Executar RuboCop
make billing  # Executar faturamento diário
make retry    # Reprocessar faturas com falha

# Sem Docker
bin/rails db:prepare
bin/rails db:seed
bin/rails server
bin/rails test
bin/rails billing:daily
bin/rails billing:retry_failed
```

---

## Cobertura de Testes

- **87 testes** cobrindo models, services e controllers
- **94%+ de cobertura** de linhas (SimpleCov)
- Testes de cenários de sucesso, falha e exceção
- Testes de idempotência (não duplicidade)
- Testes de extensibilidade (todos os métodos registrados)
