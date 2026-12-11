# frozen_string_literal: true

require 'time'
require_relative 'cron_human/version'

# Dependency-free Cron parsing, description, phrase compilation, and scheduling.
module CronHuman
  # Raised when a Cron expression or supported phrase is invalid.
  class InvalidExpressionError < ArgumentError; end

  autoload :Parser, 'cron_human/parser'
  autoload :Describer, 'cron_human/describer'
  autoload :PhraseCompiler, 'cron_human/phrase_compiler'
  autoload :Scheduler, 'cron_human/scheduler'

  class << self
    # Describe a Cron expression in English.
    def describe(expression, hour_format: :twenty_four)
      Describer.new(Parser.parse(expression), hour_format: hour_format).describe
    end

    # Convert a supported English phrase into a Cron expression.
    def from_phrase(phrase)
      expression = PhraseCompiler.new.compile(phrase)
      Parser.parse(expression)
      expression
    end

    # Return the next `count` matching times after `from`.
    def next_runs(expression, count: 5, from: Time.now)
      Scheduler.new(Parser.parse(expression)).next_runs(count: count, from: from)
    end

    # Return whether the expression is syntactically valid.
    def valid?(expression)
      Parser.parse(expression)
      true
    rescue InvalidExpressionError
      false
    end

    # Check whether a Time matches the expression to the minute.
    def matches?(expression, time)
      raise ArgumentError, 'time must be a Time' unless time.is_a?(Time)

      parsed = Parser.parse(expression)
      minute_match = parsed.minute.include?(time.min)
      hour_match = parsed.hour.include?(time.hour)
      dom = parsed.day_of_month.include?(time.day)
      dow = parsed.day_of_week.include?(time.wday)
      day_match = if parsed.wildcards[2]
                    dow
                  elsif parsed.wildcards[4]
                    dom
                  else
                    dom || dow
                  end
      minute_match && hour_match && parsed.month.include?(time.month) && day_match
    end

    # Return true if two expressions share at least one possible minute in a
    # complete 400-year Gregorian cycle.
    def overlap?(first, second)
      Scheduler.new(Parser.parse(first)).overlap?(Parser.parse(second))
    end
  end
end
