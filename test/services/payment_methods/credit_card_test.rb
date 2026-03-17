require 'test_helper'

module PaymentMethods
  class CreditCardTest < ActiveSupport::TestCase
    context '.key' do
      should 'return credit_card' do
        assert_equal 'credit_card', PaymentMethods::CreditCard.key
      end
    end

    context '.display_name' do
      should 'return translated name' do
        assert_equal I18n.t('payment_methods.credit_card'), PaymentMethods::CreditCard.display_name
      end
    end

    context '.badge_class' do
      should 'return bg-success' do
        assert_equal 'bg-success', PaymentMethods::CreditCard.badge_class
      end
    end

    context '.charge' do
      setup do
        @customer = customers(:frodo)
        @result = PaymentMethods::CreditCard.charge(@customer, 149.90)
      end

      should 'return success' do
        assert @result[:success]
      end

      should 'return translated message' do
        assert_equal I18n.t('payment_messages.credit_card_charged'), @result[:message]
      end
    end
  end
end
