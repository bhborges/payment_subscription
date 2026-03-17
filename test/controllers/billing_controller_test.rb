require 'test_helper'

class BillingControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:admin)
  end

  context 'GET #show' do
    should 'render billing page' do
      get billing_path

      assert_response :success
      assert_select 'h1', /#{I18n.t('billing.title')}/
    end
  end

  context 'POST #run_daily' do
    should 'execute billing and redirect with result' do
      post run_daily_billing_path

      assert_redirected_to billing_path
      follow_redirect!

      assert_select '.alert-success'
    end
  end

  context 'POST #retry_failed' do
    should 'reprocess failed invoices and redirect with result' do
      post retry_failed_billing_path

      assert_redirected_to billing_path
      follow_redirect!

      assert_select '.alert-success'
    end
  end
end
