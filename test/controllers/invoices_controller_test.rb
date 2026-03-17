require 'test_helper'

class InvoicesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:admin)
  end

  context 'GET #index' do
    should 'render successfully' do
      get invoices_path

      assert_response :success
      assert_select 'h1', /#{I18n.t('invoices.title')}/
    end

    should 'list all invoices' do
      get invoices_path

      assert_select 'table tbody tr', minimum: 2
    end

    context 'with status filter' do
      should 'filter by paid status' do
        get invoices_path(status: :paid)

        assert_response :success
      end

      should 'filter by failed status' do
        get invoices_path(status: :failed)

        assert_response :success
      end
    end
  end
end
