class Invoice < ApplicationRecord
  belongs_to :customer

  enum :status, { pending: 0, processing: 1, paid: 2, failed: 3 }

  validates :reference_month, presence: true, format: { with: /\A\d{4}-\d{2}\z/ }
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :reference_month, uniqueness: { scope: :customer_id, message: :taken }

  scope :for_month, ->(month) { where(reference_month: month) }

  def reference_month_formatted
    return unless reference_month

    date = Date.parse("#{reference_month}-01")
    I18n.l(date, format: '%B %Y')
  rescue Date::Error
    reference_month
  end
end
