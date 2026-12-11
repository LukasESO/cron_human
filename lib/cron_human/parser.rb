# frozen_string_literal: true

module CronHuman
  # Parses standard five-field Cron expressions and common aliases.
  class Parser
    MONTHS = {
      'JAN' => 1, 'FEB' => 2, 'MAR' => 3, 'APR' => 4, 'MAY' => 5, 'JUN' => 6,
      'JUL' => 7, 'AUG' => 8, 'SEP' => 9, 'OCT' => 10, 'NOV' => 11, 'DEC' => 12
    }.freeze
    WEEKDAYS = {
      'SUN' => 0, 'MON' => 1, 'TUE' => 2, 'WED' => 3, 'THU' => 4, 'FRI' => 5, 'SAT' => 6
    }.freeze
    ALIASES = {
      '@hourly' => '0 * * * *',
      '@daily' => '0 0 * * *',
      '@weekly' => '0 0 * * 0',
      '@monthly' => '0 0 1 * *',
      '@yearly' => '0 0 1 1 *',
      '@weekdays' => '0 0 * * 1-5'
    }.freeze
    BOUNDS = [[0, 59], [0, 23], [1, 31], [1, 12], [0, 7]].freeze

    # A parsed expression. `wildcard_days?` retains Cron's DOM/DOW OR rule.
    Parsed = Struct.new(:fields, :wildcards, :source, keyword_init: true) do
      def minute = fields[0]
      def hour = fields[1]
      def day_of_month = fields[2]
      def month = fields[3]
      def day_of_week = fields[4]
      def wildcard_days? = wildcards[2] && wildcards[4]
    end

    def self.parse(expression)
      new.parse(expression)
    end

    def parse(expression)
      raise InvalidExpressionError, 'expression must be a String' unless expression.is_a?(String)

      source = expression.strip
      source = ALIASES.fetch(source.downcase, source)
      tokens = source.split
      raise InvalidExpressionError, 'expected exactly five Cron fields' unless tokens.length == 5

      fields = tokens.each_with_index.map { |token, index| parse_field(token, index) }
      wildcards = tokens.each_with_index.map { |token, index| wildcard_field?(token, index) }
      Parsed.new(fields: fields, wildcards: wildcards, source: source).freeze
    end

    private

    def wildcard_field?(token, _index)
      token == '*'
    end

    def parse_field(field, index)
      values = field.split(',', -1).flat_map do |part|
        raise InvalidExpressionError, "empty list item in #{field.inspect}" if part.empty?

        base, step_text = part.split('/', -1)
        if part.count('/') > 1 || (step_text && step_text.empty?)
          raise InvalidExpressionError, "invalid step in #{field.inspect}"
        end

        step = step_text ? parse_number(step_text, {}, 'step') : 1
        raise InvalidExpressionError, 'step must be greater than zero' unless step.positive?

        range_values(base, step, index, stepped: !step_text.nil?)
      end
      values = values.map { |value| index == 4 && value == 7 ? 0 : value }
      values.uniq.sort.freeze
    end

    def range_values(base, step, index, stepped:)
      minimum, maximum = BOUNDS[index]
      names = case index
              when 3 then MONTHS
              when 4 then WEEKDAYS
              else {}
              end
      return (minimum..maximum).step(step).to_a if base == '*'

      endpoints = base.split('-', -1)
      raise InvalidExpressionError, "invalid range #{base.inspect}" if endpoints.length > 2 || endpoints.any?(&:empty?)

      first = parse_number(endpoints[0], names, 'value')
      last = endpoints.length == 2 ? parse_number(endpoints[1], names, 'value') : first
      validate_bound(first, minimum, maximum)
      validate_bound(last, minimum, maximum)
      last = maximum if endpoints.length == 1 && stepped
      raise InvalidExpressionError, "range start exceeds range end in #{base.inspect}" if first > last

      (first..last).step(step).to_a
    end

    def parse_number(text, names, kind)
      names.fetch(text.upcase) do
        raise InvalidExpressionError, "invalid #{kind} #{text.inspect}" unless /\A\d+\z/.match?(text)

        text.to_i
      end
    end

    def validate_bound(value, minimum, maximum)
      return if value.between?(minimum, maximum)

      raise InvalidExpressionError, "value #{value} is outside #{minimum}..#{maximum}"
    end
  end
end
