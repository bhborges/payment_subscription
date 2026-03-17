require 'test_helper'

class InvoiceTest < ActiveSupport::TestCase
  context 'validations' do
    should 'be valid with all attributes' do
      invoice = Invoice.new(
        customer: customers(:bilbo),
        reference_month: '2026-03',
        amount: 199.90,
        status: :pending
      )

      assert_predicate invoice, :valid?
    end

    should 'require customer' do
      invoice = Invoice.new(customer: nil)

      assert_not invoice.valid?
      assert_predicate invoice.errors[:customer], :any?
    end

    should 'require reference_month' do
      invoice = Invoice.new(reference_month: nil)

      assert_not invoice.valid?
      assert_includes invoice.errors[:reference_month], I18n.t('errors.messages.blank')
    end

    should 'validate reference_month format' do
      invoice = Invoice.new(reference_month: '2026-1')

      assert_not invoice.valid?
      assert_predicate invoice.errors[:reference_month], :any?

      invoice.reference_month = '01-2026'

      assert_not invoice.valid?

      invoice.reference_month = '2026-01'
      invoice.customer = customers(:bilbo)
      invoice.amount = 100

      assert_predicate invoice, :valid?
    end

    should 'require amount' do
      invoice = Invoice.new(amount: nil)

      assert_not invoice.valid?
      assert_predicate invoice.errors[:amount], :any?
    end

    should 'validate amount greater than zero' do
      invoice = Invoice.new(amount: 0)

      assert_not invoice.valid?

      invoice.amount = -5

      assert_not invoice.valid?
    end

    should 'enforce uniqueness of reference_month per customer' do
      existing = invoices(:gandalf_january)
      duplicate = Invoice.new(
        customer: existing.customer,
        reference_month: existing.reference_month,
        amount: 100
      )

      assert_not duplicate.valid?

      expected = I18n.t('activerecord.errors.models.invoice.attributes.reference_month.taken')

      assert_includes duplicate.errors[:reference_month], expected
    end

    should 'allow same month for different customers' do
      invoice = Invoice.new(
        customer: customers(:bilbo),
        reference_month: '2026-01',
        amount: 100
      )

      assert_predicate invoice, :valid?
    end
  end

  context 'status' do
    should 'default to pending' do
      invoice = Invoice.new

      assert_equal 'pending', invoice.status
    end

    should 'define enum values' do
      assert_equal 0, Invoice.statuses['pending']
      assert_equal 1, Invoice.statuses['processing']
      assert_equal 2, Invoice.statuses['paid']
      assert_equal 3, Invoice.statuses['failed']
    end

    should 'provide query methods' do
      assert_predicate invoices(:gandalf_january), :paid?
      assert_predicate invoices(:frodo_failed), :failed?
    end
  end

  context 'scopes' do
    context '.for_month' do
      should 'return invoices for the given month' do
        results = Invoice.for_month('2026-01')

        assert_includes results, invoices(:gandalf_january)
        assert_includes results, invoices(:frodo_failed)
      end
    end

    context '.paid' do
      should 'return only paid invoices' do
        results = Invoice.paid

        assert_includes results, invoices(:gandalf_january)
        assert_not_includes results, invoices(:frodo_failed)
      end
    end

    context '.failed' do
      should 'return only failed invoices' do
        results = Invoice.failed

        assert_includes results, invoices(:frodo_failed)
        assert_not_includes results, invoices(:gandalf_january)
      end
    end
  end

  context 'associations' do
    should 'belong to customer' do
      invoice = invoices(:gandalf_january)

      assert_equal customers(:gandalf), invoice.customer
    end
  end
end
