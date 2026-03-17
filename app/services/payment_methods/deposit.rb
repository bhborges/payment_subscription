module PaymentMethods
  class Deposit < Base
    def self.display_name
      I18n.t('payment_methods.deposit')
    end

    def self.badge_class
      'bg-warning text-dark'
    end

    def self.charge(customer, amount)
      message = I18n.t('payment_messages.deposit_charged')
      Rails.logger.info("#{message} for #{customer.name} - #{format('%.2f', amount)}")
      { success: true, message: message }
    end
  end
end
