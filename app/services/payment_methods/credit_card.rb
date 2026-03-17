module PaymentMethods
  class CreditCard < Base
    def self.display_name
      I18n.t('payment_methods.credit_card')
    end

    def self.badge_class
      'bg-success'
    end

    def self.charge(customer, amount)
      message = I18n.t('payment_messages.credit_card_charged')
      Rails.logger.info("#{message} for #{customer.name} - #{format('%.2f', amount)}")
      { success: true, message: message }
    end
  end
end
