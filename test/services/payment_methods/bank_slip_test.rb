require 'test_helper'

module PaymentMethods
  class BankSlipTest < ActiveSupport::TestCase
    context '.key' do
      should 'return bank_slip' do
        assert_equal 'bank_slip', PaymentMethods::BankSlip.key
      end
    end

    context '.display_name' do
      should 'return translated name' do
        assert_equal I18n.t('payment_methods.bank_slip'), PaymentMethods::BankSlip.display_name
      end
    end

    context '.badge_class' do
      should 'return bg-primary' do
        assert_equal 'bg-primary', PaymentMethods::BankSlip.badge_class
      end
    end

    context '.charge' do
      setup do
        @customer = customers(:gandalf)
        @result = PaymentMethods::BankSlip.charge(@customer, 99.90)
      end

      should 'return success' do
        assert @result[:success]
      end

      should 'return translated message' do
        assert_equal I18n.t('payment_messages.bank_slip_charged'), @result[:message]
      end
    end
  end
end
