# frozen_string_literal: true

require 'optparse'
require 'time'
require_relative '../cron_human'

module CronHuman
  # Command-line interface for cron-human.
  class CLI
    def self.run(arguments, output: $stdout, error: $stderr)
      args = arguments.dup
      command = args.shift
      case command
      when 'describe'
        expression = require_argument(args, 'Cron expression')
        hour_format = args.delete('--12-hour') ? :twelve : :twenty_four
        output.puts CronHuman.describe(expression, hour_format: hour_format)
      when 'next'
        count = 5
        parser = OptionParser.new { |options| options.on('--count COUNT', Integer) { |value| count = value } }
        parser.parse!(args)
        expression = require_argument(args, 'Cron expression')
        CronHuman.next_runs(expression, count: count).each { |time| output.puts time.iso8601 }
      when 'parse'
        output.puts CronHuman.from_phrase(require_argument(args, 'English phrase'))
      when 'validate'
        expression = require_argument(args, 'Cron expression')
        raise InvalidExpressionError, 'invalid Cron expression' unless CronHuman.valid?(expression)

        output.puts 'Valid'
      else
        raise ArgumentError, 'usage: cron-human {describe|next|parse|validate} ...'
      end
      0
    rescue ArgumentError => e
      error.puts "error: #{e.message}"
      1
    end

    def self.require_argument(args, label)
      raise ArgumentError, "#{label} is required" if args.empty?

      args.join(' ')
    end
    private_class_method :require_argument
  end
end
