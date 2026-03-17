class DashboardController < ApplicationController
  def index
    @total_customers = Customer.count
    @total_invoices = Invoice.count
    @paid_invoices = Invoice.paid.count
    @failed_invoices = Invoice.failed.count
    @pending_invoices = Invoice.pending.count
    @recent_invoices = Invoice.includes(:customer).order(created_at: :desc).limit(10)
  end
end
