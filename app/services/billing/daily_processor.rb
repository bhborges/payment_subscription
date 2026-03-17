module Billing
  class DailyProcessor
    attr_reader :results

    def initialize(date: Date.current)
      @date = date
      @results = []
    end

    def call
      customers = Customer.billable_on(@date.day)

      customers.find_each do |customer|
        process(customer)
      end

      results
    end

    private

    def process(customer)
      reference_month = @date.strftime('%Y-%m')

      if customer.invoices.exists?(reference_month: reference_month)
        @results << build_result(customer: customer, status: :skipped,
                                 message: I18n.t('billing_processor.already_billed', month: reference_month))
        return
      end

      payment_method = PaymentMethods::Base.find_by_key(customer.payment_method)

      unless payment_method
        @results << build_result(customer: customer, status: :error,
                                 message: I18n.t('billing_processor.method_not_found', method: customer.payment_method))
        return
      end

      invoice = customer.invoices.create!(
        reference_month: reference_month,
        amount: customer.amount,
        status: :processing
      )

      execute_charge(customer, invoice, payment_method)
    end

    def execute_charge(customer, invoice, payment_method)
      result = payment_method.charge(customer, invoice.amount)

      if result[:success]
        invoice.update!(status: :paid, paid_at: Time.current)
        @results << build_result(customer: customer, invoice: invoice, status: :paid, message: result[:message])
      else
        invoice.update!(status: :failed, error_message: result[:message])
        @results << build_result(customer: customer, invoice: invoice, status: :failed, message: result[:message])
      end
    rescue StandardError => e
      invoice.update!(status: :failed, error_message: e.message)
      @results << build_result(customer: customer, invoice: invoice, status: :error, message: e.message)
      Rails.logger.error(I18n.t('billing_processor.error_billing', name: customer.name, error: e.message))
    end

    def build_result(customer:, status:, message:, invoice: nil)
      { customer: customer, invoice: invoice, status: status, message: message }
    end
  end
end
