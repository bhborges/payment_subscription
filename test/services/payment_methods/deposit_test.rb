require 'test_helper'

module PaymentMethods
  class DepositTest < ActiveSupport::TestCase
    context '.key' do
      should 'return deposit' do
        assert_equal 'deposit', PaymentMethods::Deposit.key
      end
    end

    context '.display_name' do
      should 'return translated name' do
        assert_equal I18n.t('payment_methods.deposit'), PaymentMethods::Deposit.display_name
      end
    end

    context '.badge_class' do
      should 'return bg-warning text-dark' do
        assert_equal 'bg-warning text-dark', PaymentMethods::Deposit.badge_class
      end
    end

    context '.charge' do
      setup do
        @customer = customers(:gandalf)
        @result = PaymentMethods::Deposit.charge(@customer, 99.90)
      end

      should 'return success' do
        assert @result[:success]
      end

      should 'return translated message' do
        assert_equal I18n.t('payment_messages.deposit_charged'), @result[:message]
      end
    end
  end
end
