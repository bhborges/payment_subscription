class CustomersController < ApplicationController
  before_action :set_customer, only: %i[show edit update destroy]

  def index
    @customers = Customer.order(:name)
  end

  def show
    @invoices = @customer.invoices.order(reference_month: :desc)
  end

  def new
    @customer = Customer.new
  end

  def edit; end

  def create
    @customer = Customer.new(customer_params)

    if @customer.save
      redirect_to @customer, notice: t('customers.created')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @customer.update(customer_params)
      redirect_to @customer, notice: t('customers.updated')
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @customer.destroy
    redirect_to customers_path, notice: t('customers.destroyed')
  end

  private

  def set_customer
    @customer = Customer.find(params[:id])
  end

  def customer_params
    params.require(:customer).permit(:name, :email, :payment_method, :due_day, :amount)
  end
end
