class BillingController < ApplicationController
  def show; end

  def run_daily
    processor = Billing::DailyProcessor.new
    results = processor.call

    paid = results.count { |r| r[:status] == :paid }
    failed = results.count { |r| r[:status] == :failed }
    skipped = results.count { |r| r[:status] == :skipped }

    redirect_to billing_path, notice: t('billing.run_daily_result', paid: paid, failed: failed, skipped: skipped)
  end

  def retry_failed
    processor = Billing::RetryProcessor.new
    results = processor.call

    paid = results.count { |r| r[:status] == :paid }

    redirect_to billing_path, notice: t('billing.retry_result', paid: paid, total: results.size)
  end
end
