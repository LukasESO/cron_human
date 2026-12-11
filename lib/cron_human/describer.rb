# frozen_string_literal: true

module CronHuman
  # Converts parsed Cron fields to concise English descriptions.
  class Describer
    WEEKDAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze
    MONTH_NAMES = %w[January February March April May June July August September October November December].freeze

    def initialize(parsed, hour_format: :twenty_four)
      @parsed = parsed
      @hour_format = hour_format
      raise ArgumentError, 'hour_format must be :twenty_four or :twelve' unless %i[twenty_four
                                                                                   twelve].include?(hour_format)
    end

    def describe
      parts = [time_description]
      date = date_description
      parts << date unless date.empty?
      parts.join(', ')
    end

    private

    def time_description
      return 'Every minute' if all?(0, 0..59) && all?(1, 0..23)
      return "Every #{step_size(0)} minutes" if step_field?(0) && all?(1, 0..23)

      return "At #{format_time(@parsed.hour.first, @parsed.minute.first)}" if fixed_field?(0) && fixed_field?(1)

      if fixed_field?(0) && contiguous?(@parsed.hour)
        return "At minute #{@parsed.minute.first}, between #{format_time(@parsed.hour.first, 0)} and " \
               "#{format_time(@parsed.hour.last, 59)}"
      end

      if step_field?(0) && contiguous?(@parsed.hour)
        return "Every #{step_size(0)} minutes, between #{format_time(@parsed.hour.first, 0)} and " \
               "#{format_time(@parsed.hour.last, 59)}"
      end

      minutes = describe_values(@parsed.minute, 0..59)
      hours = describe_values(@parsed.hour, 0..23)
      return "At minute #{minutes} of #{hours}" unless minutes == 'every minute'

      "At #{hours}"
    end

    def date_description
      month_text = if all?(3, 1..12)
                     ''
                   elsif @parsed.month.length == 1
                     "in #{MONTH_NAMES[@parsed.month.first - 1]}"
                   else
                     "in #{list_words(@parsed.month.map { |month| MONTH_NAMES[month - 1] })}"
                   end

      day_text = if !all?(2, 1..31) && !all?(4, 0..6)
                   "on day #{list_words(@parsed.day_of_month.map(&:to_s))} or " \
                     "#{list_words(@parsed.day_of_week.map { |day| WEEKDAY_NAMES[day] })}"
                 elsif !all?(2, 1..31)
                   "on day #{list_words(@parsed.day_of_month.map(&:to_s))}"
                 elsif !all?(4, 0..6)
                   weekday_description
                 else
                   ''
                 end
      [day_text, month_text].reject(&:empty?).join(' ')
    end

    def weekday_description
      days = @parsed.day_of_week
      return 'Monday through Friday' if days == [1, 2, 3, 4, 5]
      return "on #{WEEKDAY_NAMES[days.first]}" if days.length == 1
      return "on #{WEEKDAY_NAMES[days.first]} through #{WEEKDAY_NAMES[days.last]}" if contiguous?(days)

      "on #{list_words(days.map { |day| WEEKDAY_NAMES[day] })}"
    end

    def format_time(hour, minute)
      if @hour_format == :twelve
        suffix = hour < 12 ? 'AM' : 'PM'
        displayed_hour = hour % 12
        displayed_hour = 12 if displayed_hour.zero?
        format('%<hour>02d:%<minute>02d %<suffix>s', hour: displayed_hour, minute: minute, suffix: suffix)
      else
        format('%<hour>02d:%<minute>02d', hour: hour, minute: minute)
      end
    end

    def fixed_field?(index)
      @parsed.fields[index].length == 1
    end

    def all?(index, range)
      @parsed.fields[index] == range.to_a
    end

    def step_field?(index)
      field = @parsed.fields[index]
      field.length > 1 && field.first.zero? && field.each_cons(2).map { |a, b| b - a }.uniq.length == 1
    end

    def step_size(index)
      @parsed.fields[index][1] - @parsed.fields[index][0]
    end

    def contiguous?(values)
      values.each_cons(2).all? { |left, right| right == left + 1 }
    end

    def describe_values(values, full_range)
      return 'every minute' if values == full_range.to_a
      return values.first.to_s if values.length == 1
      return "every #{values[1] - values[0]}" if step_field_values?(values)

      list_words(values.map(&:to_s))
    end

    def step_field_values?(values)
      values.first.zero? && values.each_cons(2).map { |a, b| b - a }.uniq.length == 1
    end

    def list_words(items)
      return items.first.to_s if items.length == 1
      return "#{items[0]} and #{items[1]}" if items.length == 2

      "#{items[0...-1].join(', ')}, and #{items.last}"
    end
  end
end
