class Customer < ApplicationRecord
  has_many :invoices, dependent: :destroy

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :payment_method, presence: true
  validates :due_day, presence: true, numericality: { only_integer: true, in: 1..28 }
  validates :amount, presence: true, numericality: { greater_than: 0 }

  validate :payment_method_must_be_valid

  scope :billable_on, ->(day) { where(due_day: day) }

  def payment_method_display_name
    klass = PaymentMethods::Base.find_by_key(payment_method)
    klass&.display_name || payment_method
  end

  def payment_method_badge_class
    klass = PaymentMethods::Base.find_by_key(payment_method)
    klass&.badge_class || 'bg-secondary'
  end

  private

  def payment_method_must_be_valid
    return if payment_method.blank?

    errors.add(:payment_method, :invalid_method) unless PaymentMethods::Base.find_by_key(payment_method)
  end
end
