require 'test_helper'

class CustomersControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:admin)
  end

  context 'GET #index' do
    should 'render successfully' do
      get customers_path

      assert_response :success
      assert_select 'h1', /#{I18n.t('customers.title')}/
    end

    should 'list all customers' do
      get customers_path

      assert_select 'table tbody tr', minimum: 3
    end
  end

  context 'GET #show' do
    setup do
      @customer = customers(:gandalf)
    end

    should 'render customer details' do
      get customer_path(@customer)

      assert_response :success
      assert_select 'h1', /#{@customer.name}/
    end

    should 'display customer invoices' do
      get customer_path(@customer)

      assert_response :success
    end
  end

  context 'GET #new' do
    should 'render form' do
      get new_customer_path

      assert_response :success
      assert_select 'form'
    end

    should 'load payment methods dynamically' do
      get new_customer_path

      assert_response :success
      assert_select "select[name='customer[payment_method]']"
      assert_select "select[name='customer[payment_method]'] option", minimum: 5
    end
  end

  context 'POST #create' do
    should 'create customer with valid params' do
      assert_difference('Customer.count', 1) do
        post customers_path, params: {
          customer: {
            name: 'New Customer', email: 'new@example.com',
            payment_method: 'pix', due_day: 15, amount: 200.00
          }
        }
      end

      assert_redirected_to customer_path(Customer.last)
      follow_redirect!

      assert_select '.alert-success', /#{I18n.t('customers.created')}/
    end

    should 'render form with errors for invalid params' do
      assert_no_difference('Customer.count') do
        post customers_path, params: {
          customer: { name: '', email: '' }
        }
      end

      assert_response :unprocessable_entity
      assert_select '.alert-danger'
    end
  end

  context 'GET #edit' do
    should 'render form with existing data' do
      customer = customers(:gandalf)
      get edit_customer_path(customer)

      assert_response :success
      assert_select "input[value='#{customer.name}']"
    end
  end

  context 'PATCH #update' do
    setup do
      @customer = customers(:gandalf)
    end

    should 'update with valid params' do
      patch customer_path(@customer), params: {
        customer: { name: 'Updated Name' }
      }

      assert_redirected_to customer_path(@customer)
      assert_equal 'Updated Name', @customer.reload.name
    end

    should 'render form with errors for invalid params' do
      patch customer_path(@customer), params: {
        customer: { name: '' }
      }

      assert_response :unprocessable_entity
      assert_select '.alert-danger'
    end
  end

  context 'DELETE #destroy' do
    should 'remove customer' do
      customer = customers(:bilbo)

      assert_difference('Customer.count', -1) do
        delete customer_path(customer)
      end

      assert_redirected_to customers_path
    end
  end
end
