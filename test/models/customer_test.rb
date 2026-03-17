require 'test_helper'

class CustomerTest < ActiveSupport::TestCase
  context 'validations' do
    should 'be valid with all attributes' do
      customer = Customer.new(
        name: 'Test User',
        email: 'test@example.com',
        payment_method: 'bank_slip',
        due_day: 10,
        amount: 99.90
      )

      assert_predicate customer, :valid?
    end

    should 'require name' do
      customer = Customer.new(name: nil)

      assert_not customer.valid?
      assert_includes customer.errors[:name], I18n.t('errors.messages.blank')
    end

    should 'require email' do
      customer = Customer.new(email: nil)

      assert_not customer.valid?
      assert_includes customer.errors[:email], I18n.t('errors.messages.blank')
    end

    should 'validate email format' do
      customer = Customer.new(email: 'invalid')

      assert_not customer.valid?
      assert_predicate customer.errors[:email], :any?
    end

    should 'validate email uniqueness' do
      existing = customers(:gandalf)
      customer = Customer.new(email: existing.email)

      assert_not customer.valid?
      assert_includes customer.errors[:email], I18n.t('errors.messages.taken')
    end

    should 'require payment_method' do
      customer = Customer.new(payment_method: nil)

      assert_not customer.valid?
      assert_includes customer.errors[:payment_method], I18n.t('errors.messages.blank')
    end

    should 'reject invalid payment_method' do
      customer = Customer.new(
        name: 'Test', email: 't@example.com',
        payment_method: 'invalid_method', due_day: 10, amount: 100
      )

      assert_not customer.valid?

      expected = I18n.t('activerecord.errors.models.customer.attributes.payment_method.invalid_method')

      assert_includes customer.errors[:payment_method], expected
    end

    should 'accept all registered payment methods' do
      PaymentMethods::Base.available_methods.each do |method|
        customer = Customer.new(
          name: 'Test', email: "#{method.key}@example.com",
          payment_method: method.key, due_day: 10, amount: 100
        )

        assert_predicate customer, :valid?, "Should accept payment method: #{method.key}"
      end
    end

    should 'require due_day' do
      customer = Customer.new(due_day: nil)

      assert_not customer.valid?
      assert_predicate customer.errors[:due_day], :any?
    end

    should 'validate due_day between 1 and 28' do
      customer = Customer.new(due_day: 0)

      assert_not customer.valid?

      customer.due_day = 29

      assert_not customer.valid?

      customer.due_day = 15
      customer.name = 'Test'
      customer.email = 'due@example.com'
      customer.payment_method = 'pix'
      customer.amount = 100

      assert_predicate customer, :valid?
    end

    should 'require amount' do
      customer = Customer.new(amount: nil)

      assert_not customer.valid?
      assert_predicate customer.errors[:amount], :any?
    end

    should 'validate amount greater than zero' do
      customer = Customer.new(amount: 0)

      assert_not customer.valid?

      customer.amount = -10

      assert_not customer.valid?
    end
  end

  context 'scopes' do
    context '.billable_on' do
      should 'return customers with matching due_day' do
        gandalf = customers(:gandalf)
        results = Customer.billable_on(gandalf.due_day)

        assert_includes results, gandalf
        assert_not_includes results, customers(:frodo)
      end
    end
  end

  context '#payment_method_display_name' do
    should 'return translated display name' do
      customer = customers(:gandalf)

      assert_equal I18n.t('payment_methods.bank_slip'), customer.payment_method_display_name
    end
  end

  context '#payment_method_badge_class' do
    should 'return badge class from payment method' do
      customer = customers(:gandalf)

      assert_equal 'bg-primary', customer.payment_method_badge_class
    end

    should 'return bg-secondary for unknown method' do
      customer = Customer.new(payment_method: 'unknown')

      assert_equal 'bg-secondary', customer.payment_method_badge_class
    end
  end

  context 'associations' do
    setup do
      @customer = customers(:gandalf)
    end

    should 'have many invoices' do
      assert_respond_to @customer, :invoices
      assert_operator @customer.invoices.count, :>=, 1
    end

    should 'destroy invoices on destroy' do
      invoice_count = @customer.invoices.count

      assert_predicate invoice_count, :positive?

      assert_difference('Invoice.count', -invoice_count) do
        @customer.destroy
      end
    end
  end
end
