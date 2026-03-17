require 'test_helper'

class DashboardControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:admin)
  end

  context 'GET #index' do
    should 'render successfully' do
      get root_path

      assert_response :success
      assert_select 'h1', /Dashboard/
    end

    should 'display statistics cards' do
      get root_path

      assert_select '.card', minimum: 4
    end

    should 'display recent invoices' do
      get root_path

      assert_select 'table'
    end
  end
end
