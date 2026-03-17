module Billing
  class RetryProcessor
    attr_reader :results

    def initialize
      @results = []
    end

    def call
      invoices = Invoice.failed.includes(:customer)

      invoices.find_each do |invoice|
        retry_invoice(invoice)
      end

      results
    end

    private

    def retry_invoice(invoice)
      customer = invoice.customer
      payment_method = PaymentMethods::Base.find_by_key(customer.payment_method)

      unless payment_method
        @results << build_result(invoice: invoice, status: :error,
                                 message: I18n.t('billing_processor.method_not_found', method: customer.payment_method))
        return
      end

      invoice.update!(status: :processing, error_message: nil)
      execute_charge(invoice, customer, payment_method)
    rescue StandardError => e
      invoice.update!(status: :failed, error_message: e.message)
      @results << build_result(invoice: invoice, status: :error, message: e.message)
      Rails.logger.error(I18n.t('billing_processor.error_retrying', id: invoice.id, error: e.message))
    end

    def execute_charge(invoice, customer, payment_method)
      result = payment_method.charge(customer, invoice.amount)

      if result[:success]
        invoice.update!(status: :paid, paid_at: Time.current)
        @results << build_result(invoice: invoice, status: :paid, message: result[:message])
      else
        invoice.update!(status: :failed, error_message: result[:message])
        @results << build_result(invoice: invoice, status: :failed, message: result[:message])
      end
    end

    def build_result(invoice:, status:, message:)
      { invoice: invoice, status: status, message: message }
    end
  end
end
