source "https://rubygems.org"

gem "rails", "~> 8.1.2"
gem "sprockets-rails"
gem "sqlite3", ">= 1.4"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "devise"
gem "tzinfo-data", platforms: %i[windows jruby]
gem "bootsnap", require: false
gem "minitest", "~> 5.25"

group :development, :test do
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "rubocop", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-minitest", require: false
end

group :development do
  gem "web-console"
end

group :test do
  gem "simplecov", require: false
  gem "shoulda-context"
end

