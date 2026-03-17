namespace :billing do
  desc 'Process billing for customers with due date today'
  task daily: :environment do
    date = ENV.fetch('DATE', Date.current.to_s)
    processor = Billing::DailyProcessor.new(date: Date.parse(date))
    results = processor.call

    puts "\n=== #{I18n.t('rake.billing_report')} ==="
    puts "#{I18n.t('rake.date')}: #{date}"
    puts "#{I18n.t('rake.total')}: #{results.size}"
    puts "#{I18n.t('rake.paid')}: #{results.count { |r| r[:status] == :paid }}"
    puts "#{I18n.t('rake.failures')}: #{results.count { |r| r[:status] == :failed }}"
    puts "#{I18n.t('rake.skipped')}: #{results.count { |r| r[:status] == :skipped }}"
    puts ''

    results.each do |result|
      puts "  [#{result[:status].upcase}] #{result[:customer].name} - #{result[:message]}"
    end

    puts "================================\n"
  end

  desc 'Retry failed invoices'
  task retry_failed: :environment do
    processor = Billing::RetryProcessor.new
    results = processor.call

    puts "\n=== #{I18n.t('rake.retry_report')} ==="
    puts "#{I18n.t('rake.total')}: #{results.size}"
    puts "#{I18n.t('rake.recovered')}: #{results.count { |r| r[:status] == :paid }}"
    puts "#{I18n.t('rake.failures')}: #{results.count { |r| r[:status] == :failed }}"
    puts ''

    results.each do |result|
      customer = result[:invoice].customer
      puts "  [#{result[:status].upcase}] #{customer.name} - Invoice ##{result[:invoice].id} - #{result[:message]}"
    end

    puts "===========================\n"
  end
end
