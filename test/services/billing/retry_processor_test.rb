require 'test_helper'

module Billing
  class RetryProcessorTest < ActiveSupport::TestCase
    context '#call' do
      context 'with failed invoices' do
        setup do
          @invoice = invoices(:frodo_failed)
        end

        should 'retry and mark as paid on success' do
          assert_predicate @invoice, :failed?

          results = Billing::RetryProcessor.new.call
          @invoice.reload

          assert_predicate @invoice, :paid?
          assert_predicate @invoice.paid_at, :present?

          paid = results.select { |r| r[:status] == :paid }

          assert(paid.any? { |r| r[:invoice] == @invoice })
        end

        should 'clear error message on success' do
          assert_predicate @invoice.error_message, :present?

          Billing::RetryProcessor.new.call
          @invoice.reload

          assert_predicate @invoice, :paid?
          assert_nil @invoice.error_message
        end
      end

      context 'with non-failed invoices' do
        should 'not process paid invoices' do
          paid_invoice = invoices(:gandalf_january)

          assert_predicate paid_invoice, :paid?

          assert_no_changes -> { paid_invoice.reload.status } do
            Billing::RetryProcessor.new.call
          end
        end
      end

      context 'when retry fails' do
        setup do
          @invoice = invoices(:frodo_failed)
        end

        should 'keep invoice as failed with new error' do
          PaymentMethods::CreditCard.stub(:charge, ->(_c, _a) { { success: false, message: 'Falha novamente' } }) do
            results = Billing::RetryProcessor.new.call
            @invoice.reload

            assert_predicate @invoice, :failed?
            assert_equal 'Falha novamente', @invoice.error_message

            failed = results.select { |r| r[:status] == :failed }

            assert(failed.any? { |r| r[:invoice] == @invoice })
          end
        end
      end

      context 'when exception occurs during retry' do
        setup do
          @invoice = invoices(:frodo_failed)
        end

        should 'handle exception and keep invoice as failed' do
          PaymentMethods::CreditCard.stub(:charge, ->(_c, _a) { raise StandardError, 'Timeout' }) do
            results = Billing::RetryProcessor.new.call
            @invoice.reload

            assert_predicate @invoice, :failed?
            assert_equal 'Timeout', @invoice.error_message

            errors = results.select { |r| r[:status] == :error }

            assert(errors.any? { |r| r[:invoice] == @invoice })
          end
        end
      end

      context 'results format' do
        should 'return array with expected keys' do
          results = Billing::RetryProcessor.new.call

          assert_kind_of Array, results

          results.each do |result|
            assert result.key?(:invoice)
            assert result.key?(:status)
            assert result.key?(:message)
          end
        end
      end
    end
  end
end
