class InvoicesController < ApplicationController
  def index
    @invoices = Invoice.includes(:customer).order(created_at: :desc)
    @invoices = @invoices.where(status: params[:status]) if params[:status].present?
  end
end
