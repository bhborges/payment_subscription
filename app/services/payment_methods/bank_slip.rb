module PaymentMethods
  class BankSlip < Base
    def self.display_name
      I18n.t('payment_methods.bank_slip')
    end

    def self.badge_class
      'bg-primary'
    end

    def self.charge(customer, amount)
      message = I18n.t('payment_messages.bank_slip_charged')
      Rails.logger.info("#{message} for #{customer.name} - #{format('%.2f', amount)}")
      { success: true, message: message }
    end
  end
end
