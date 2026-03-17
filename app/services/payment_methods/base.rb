module PaymentMethods
  class Base
    class << self
      def available_methods
        ensure_all_loaded!
        descendants.sort_by(&:key)
      end

      def find_by_key(key)
        available_methods.find { |m| m.key == key }
      end

      def options_for_select
        available_methods.map { |m| [m.display_name, m.key] }
      end

      def key
        name.demodulize.underscore
      end

      def display_name
        key.humanize
      end

      def badge_class
        'bg-secondary'
      end

      def charge(_customer, _amount)
        raise NotImplementedError
      end

      private

      def ensure_all_loaded!
        Dir[File.join(__dir__, '*.rb')].each do |file|
          basename = File.basename(file, '.rb')
          next if basename == 'base'

          "PaymentMethods::#{basename.camelize}".constantize
        end
      end
    end
  end
end
