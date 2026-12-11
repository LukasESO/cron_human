# frozen_string_literal: true

module CronHuman
  # Compiles a deliberately small, deterministic subset of English into Cron.
  class PhraseCompiler
    WEEKDAYS = {
      'sunday' => 0, 'monday' => 1, 'tuesday' => 2, 'wednesday' => 3,
      'thursday' => 4, 'friday' => 5, 'saturday' => 6
    }.freeze

    def compile(phrase)
      raise ArgumentError, 'phrase must be a String' unless phrase.is_a?(String)

      text = phrase.strip.downcase
      case text
      when /\Aevery (\d+) minutes?\z/
        interval = Regexp.last_match(1).to_i
        raise InvalidExpressionError, 'minute interval must be between 1 and 59' unless interval.between?(1, 59)

        "*/#{interval} * * * *"
      when /\Aevery day at (\d{1,2}):(\d{2})\z/
        at_time(Regexp.last_match(1), Regexp.last_match(2))
      when /\Aevery weekday at (\d{1,2}):(\d{2})\z/
        validate_time(Regexp.last_match(1), Regexp.last_match(2))
        "#{minute} #{hour} * * 1-5"
      when /\Aevery (.+) at (\d{1,2}):(\d{2})\z/
        days = parse_weekdays(Regexp.last_match(1))
        validate_time(Regexp.last_match(2), Regexp.last_match(3))
        "#{minute} #{hour} * * #{days.join(',')}"
      when /\Aon the (\d+)(st|nd|rd|th) of every month at (\d{1,2}):(\d{2})\z/
        day_text, suffix, hour_text, minute_text = Regexp.last_match.captures
        day = day_text.to_i
        raise InvalidExpressionError, 'day of month must be between 1 and 31' unless day.between?(1, 31)
        raise InvalidExpressionError, 'ordinal suffix does not match day of month' unless suffix == ordinal_suffix(day)

        validate_time(hour_text, minute_text)
        "#{minute} #{hour} #{day} * *"
      else
        raise InvalidExpressionError, "unsupported phrase: #{phrase.inspect}"
      end
    end

    private

    def at_time(hour_text, minute_text)
      validate_time(hour_text, minute_text)
      "#{minute} #{hour} * * *"
    end

    def validate_time(hour_text, minute_text)
      @hour = hour_text.to_i
      @minute = minute_text.to_i
      return if @hour.between?(0, 23) && minute_text.match?(/\A\d{2}\z/) && @minute.between?(0, 59)

      raise InvalidExpressionError, 'time must be between 00:00 and 23:59'
    end

    def parse_weekdays(text)
      names = text.split(/\s+and\s+|\s*,\s*/)
      raise InvalidExpressionError, 'weekday list cannot be empty' if names.empty?

      names.map do |name|
        WEEKDAYS.fetch(name) { raise InvalidExpressionError, "unknown weekday #{name.inspect}" }
      end.uniq.sort
    end

    def ordinal_suffix(day)
      return 'th' if (11..13).cover?(day % 100)

      { 1 => 'st', 2 => 'nd', 3 => 'rd' }.fetch(day % 10, 'th')
    end

    def hour = @hour.to_s
    def minute = @minute.to_s
  end
end
