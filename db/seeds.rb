User.find_or_create_by!(email: 'admin@billing.com') do |u|
  u.password = 'password'
  u.password_confirmation = 'password'
end

customers_data = [
  { name: 'Gandalf Grey', email: 'gandalf@exemplo.com', payment_method: 'credit_card', due_day: 15, amount: 149.90 },
  { name: 'Frodo Baggins', email: 'frodo@exemplo.com', payment_method: 'bank_slip', due_day: 10, amount: 99.90 },
  { name: 'Samwise Gamgee', email: 'samwise@exemplo.com', payment_method: 'pix', due_day: 20, amount: 79.90 },
  { name: 'Peregrin Took', email: 'peregrin@exemplo.com', payment_method: 'deposit', due_day: 5, amount: 199.90 },
  {
    name: 'Meriadoc Brandybuck', email: 'meriadoc@exemplo.com', payment_method: 'credit_card',
    due_day: Date.current.day.clamp(1, 28), amount: 299.90
  }
]

customers_data.each do |attrs|
  Customer.find_or_create_by!(email: attrs[:email]) do |c|
    c.assign_attributes(attrs)
  end
end

Rails.logger.debug { "Seeded #{Customer.count} customers" }
