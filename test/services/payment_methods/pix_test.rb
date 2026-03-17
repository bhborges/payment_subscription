require 'test_helper'

module PaymentMethods
  class PixTest < ActiveSupport::TestCase
    context '.key' do
      should 'return pix' do
        assert_equal 'pix', PaymentMethods::Pix.key
      end
    end

    context '.display_name' do
      should 'return translated name' do
        assert_equal I18n.t('payment_methods.pix'), PaymentMethods::Pix.display_name
      end
    end

    context '.badge_class' do
      should 'return bg-info' do
        assert_equal 'bg-info', PaymentMethods::Pix.badge_class
      end
    end

    context '.charge' do
      setup do
        @customer = customers(:bilbo)
        @result = PaymentMethods::Pix.charge(@customer, 199.90)
      end

      should 'return success' do
        assert @result[:success]
      end

      should 'return translated message' do
        assert_equal I18n.t('payment_messages.pix_charged'), @result[:message]
      end
    end
  end
end
