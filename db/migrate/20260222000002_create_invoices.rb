class CreateInvoices < ActiveRecord::Migration[7.2]
  def change
    create_table :invoices do |t|
      t.references :customer, null: false, foreign_key: true
      t.string :reference_month, null: false
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.integer :status, default: 0, null: false
      t.datetime :paid_at
      t.text :error_message

      t.timestamps
    end

    add_index :invoices, %i[customer_id reference_month], unique: true
    add_index :invoices, :status
    add_index :invoices, :reference_month
  end
end
