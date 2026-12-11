# frozen_string_literal: true

require 'date'

module CronHuman
  # Calendar-based scheduler. It visits only allowed months and matching dates,
  # rather than advancing one minute at a time.
  class Scheduler
    GREGORIAN_CYCLE_YEARS = 400

    def initialize(parsed)
      @parsed = parsed
    end

    def next_runs(count:, from:)
      raise ArgumentError, 'count must be a non-negative Integer' unless count.is_a?(Integer) && count >= 0
      raise ArgumentError, 'from must be a Time' unless from.is_a?(Time)
      return [] if count.zero?

      results = []
      first_year = from.year
      cycle_start = first_year
      loop do
        previous_count = results.length
        (cycle_start...(cycle_start + GREGORIAN_CYCLE_YEARS)).each do |year|
          @parsed.month.each do |month|
            next if year == from.year && month < from.month

            days_in_month = Date.new(year, month, -1).day
            (1..days_in_month).each do |day|
              date = Date.new(year, month, day)
              next unless matching_day?(date)
              next if date < Date.new(from.year, from.month, from.day)

              return results if add_date_runs?(results, date, from, count)
            end
          end
        end

        raise InvalidExpressionError, 'expression has no possible execution date' if results.length == previous_count

        cycle_start += GREGORIAN_CYCLE_YEARS
        first_year = cycle_start
      end
    end

    def overlap?(other)
      return false if !@parsed.minute.intersect?(other.minute) || !@parsed.hour.intersect?(other.hour)

      (2000..2399).any? do |year|
        (@parsed.month & other.month).any? do |month|
          days_in_month = Date.new(year, month, -1).day
          (1..days_in_month).any? do |day|
            date = Date.new(year, month, day)
            matching_day?(date) && other_day_matches?(other, date)
          end
        end
      end
    end

    private

    def matching_day?(date)
      dom = @parsed.day_of_month.include?(date.day)
      dow = @parsed.day_of_week.include?(date.wday)
      if @parsed.wildcards[2]
        dow
      elsif @parsed.wildcards[4]
        dom
      else
        dom || dow
      end
    end

    def other_day_matches?(other, date)
      dom = other.day_of_month.include?(date.day)
      dow = other.day_of_week.include?(date.wday)
      if other.wildcards[2]
        dow
      elsif other.wildcards[4]
        dom
      else
        dom || dow
      end
    end

    def add_date_runs?(results, date, from, count)
      @parsed.hour.product(@parsed.minute).each do |hour, minute|
        candidate = Time.new(date.year, date.month, date.day, hour, minute, 0, from.utc_offset)
        results << candidate if candidate > from
        break if results.length == count
      end
      results.length == count
    end
  end
end
