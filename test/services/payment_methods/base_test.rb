require 'test_helper'

module PaymentMethods
  class BaseTest < ActiveSupport::TestCase
    context '.available_methods' do
      should 'return all registered payment methods' do
        methods = PaymentMethods::Base.available_methods

        assert_operator methods.size, :>=, 4

        keys = methods.map(&:key)

        assert_includes keys, 'bank_slip'
        assert_includes keys, 'credit_card'
        assert_includes keys, 'deposit'
        assert_includes keys, 'pix'
      end
    end

    context '.find_by_key' do
      should 'return correct class for known key' do
        klass = PaymentMethods::Base.find_by_key('bank_slip')

        assert_equal PaymentMethods::BankSlip, klass
      end

      should 'return nil for unknown key' do
        assert_nil PaymentMethods::Base.find_by_key('unknown')
      end
    end

    context '.options_for_select' do
      should 'return array of label-value pairs' do
        options = PaymentMethods::Base.options_for_select

        assert_kind_of Array, options
        assert(options.all? { |opt| opt.is_a?(Array) && opt.size == 2 })

        labels = options.map(&:first)
        values = options.map(&:last)

        assert_includes values, 'bank_slip'
        assert_includes labels, I18n.t('payment_methods.bank_slip')
      end
    end

    context '.key' do
      should 'derive from class name' do
        assert_equal 'bank_slip', PaymentMethods::BankSlip.key
        assert_equal 'credit_card', PaymentMethods::CreditCard.key
        assert_equal 'pix', PaymentMethods::Pix.key
        assert_equal 'deposit', PaymentMethods::Deposit.key
      end
    end

    context '.charge' do
      should 'raise NotImplementedError on Base' do
        assert_raises(NotImplementedError) do
          PaymentMethods::Base.charge(nil, nil)
        end
      end
    end

    context '.badge_class' do
      should 'return bg-secondary as default on Base' do
        assert_equal 'bg-secondary', PaymentMethods::Base.badge_class
      end

      should 'return a badge class for all concrete methods' do
        PaymentMethods::Base.available_methods.each do |method|
          assert_kind_of String, method.badge_class
          assert_predicate method.badge_class, :present?, "#{method.name} should define a badge_class"
        end
      end
    end

    context 'interface compliance' do
      should 'respond to charge for all concrete methods' do
        PaymentMethods::Base.available_methods.each do |method|
          assert_respond_to method, :charge, "#{method.name} should respond to charge"
        end
      end

      should 'respond to display_name for all concrete methods' do
        PaymentMethods::Base.available_methods.each do |method|
          assert_respond_to method, :display_name, "#{method.name} should respond to display_name"
          assert_kind_of String, method.display_name
          assert_predicate method.display_name, :present?
        end
      end
    end
  end
end
