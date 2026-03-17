module PaymentMethods
  class Pix < Base
    def self.display_name
      I18n.t('payment_methods.pix')
    end

    def self.badge_class
      'bg-info'
    end

    def self.charge(customer, amount)
      message = I18n.t('payment_messages.pix_charged')
      Rails.logger.info("#{message} for #{customer.name} - #{format('%.2f', amount)}")
      { success: true, message: message }
    end
  end
end
