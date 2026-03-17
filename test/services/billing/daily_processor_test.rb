require 'test_helper'

module Billing
  class DailyProcessorTest < ActiveSupport::TestCase
    context '#call' do
      context 'with customers matching due_day' do
        setup do
          @gandalf = customers(:gandalf)
          @date = Date.new(2026, 2, @gandalf.due_day)
        end

        should 'process and charge customers' do
          results = Billing::DailyProcessor.new(date: @date).call
          paid_results = results.select { |r| r[:status] == :paid }

          assert(paid_results.any? { |r| r[:customer] == @gandalf })
        end

        should 'return results array with expected keys' do
          results = Billing::DailyProcessor.new(date: @date).call

          assert_kind_of Array, results

          results.each do |result|
            assert result.key?(:customer)
            assert result.key?(:status)
            assert result.key?(:message)
          end
        end
      end

      context 'when creating invoices' do
        setup do
          @bilbo = customers(:bilbo)
          @date = Date.new(2026, 3, @bilbo.due_day)
        end

        should 'create an invoice for the customer' do
          assert_difference('Invoice.count', 1) do
            Billing::DailyProcessor.new(date: @date).call
          end

          invoice = @bilbo.invoices.find_by(reference_month: '2026-03')

          assert_predicate invoice, :present?
          assert_predicate invoice, :paid?
          assert_equal @bilbo.amount, invoice.amount
        end
      end

      context 'with idempotency' do
        setup do
          @gandalf = customers(:gandalf)
          @date = Date.new(2026, 1, @gandalf.due_day)
        end

        should 'not duplicate invoice for same month' do
          assert_no_difference('Invoice.count') do
            Billing::DailyProcessor.new(date: @date).call
          end
        end

        should 'mark customer as skipped' do
          results = Billing::DailyProcessor.new(date: @date).call
          skipped = results.select { |r| r[:status] == :skipped }

          assert(skipped.any? { |r| r[:customer] == @gandalf })
        end
      end

      context 'when payment fails' do
        setup do
          @bilbo = customers(:bilbo)
          @date = Date.new(2026, 4, @bilbo.due_day)
        end

        should 'mark invoice as failed' do
          PaymentMethods::Pix.stub(:charge, ->(_c, _a) { { success: false, message: 'Gateway indisponível' } }) do
            results = Billing::DailyProcessor.new(date: @date).call
            failed = results.select { |r| r[:status] == :failed }

            assert(failed.any? { |r| r[:customer] == @bilbo })

            invoice = @bilbo.invoices.find_by(reference_month: '2026-04')

            assert_predicate invoice, :failed?
            assert_equal 'Gateway indisponível', invoice.error_message
          end
        end
      end

      context 'when an exception occurs' do
        setup do
          @bilbo = customers(:bilbo)
          @date = Date.new(2026, 5, @bilbo.due_day)
        end

        should 'handle exception and mark invoice as failed' do
          PaymentMethods::Pix.stub(:charge, ->(_c, _a) { raise StandardError, 'Conexão recusada' }) do
            results = Billing::DailyProcessor.new(date: @date).call
            error = results.select { |r| r[:status] == :error }

            assert(error.any? { |r| r[:customer] == @bilbo })

            invoice = @bilbo.invoices.find_by(reference_month: '2026-05')

            assert_predicate invoice, :failed?
            assert_equal 'Conexão recusada', invoice.error_message
          end
        end
      end

      context 'with no matching customers' do
        should 'not process customers with different due_day' do
          date = Date.new(2026, 3, 1)
          results = Billing::DailyProcessor.new(date: date).call
          customer_ids = results.map { |r| r[:customer].id }

          assert_not_includes customer_ids, customers(:gandalf).id
          assert_not_includes customer_ids, customers(:frodo).id
          assert_not_includes customer_ids, customers(:bilbo).id
        end
      end
    end
  end
end
