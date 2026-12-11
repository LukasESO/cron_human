# frozen_string_literal: true

require_relative 'test_helper'
require 'stringio'
require 'cron_human/cli'

class CronHumanTest < Minitest::Test
  def test_parses_lists_ranges_steps_and_names
    assert CronHuman.valid?('1,2,3 0-5 */2 JAN-MAR MON-FRI')
    assert CronHuman.valid?('0 0 * * 7')
    parsed = CronHuman::Parser.parse('*/15 9-17 1,15 JAN-MAR SUN-SAT')
    assert_equal [0, 15, 30, 45], parsed.minute
    assert_equal (9..17).to_a, parsed.hour
    assert_equal [1, 15], parsed.day_of_month
    assert_equal [1, 2, 3], parsed.month
    assert_equal (0..6).to_a, parsed.day_of_week
    assert_equal [10, 20, 30, 40, 50], CronHuman::Parser.parse('10/10 * * * *').minute
    refute CronHuman.valid?('60 * * * *')
    refute CronHuman.valid?('* * *')
  end

  def test_aliases_and_descriptions
    assert_equal '0 0 * * 1-5', CronHuman::Parser.parse('@weekdays').source
    assert_equal 'Every 15 minutes, between 09:00 and 17:59, Monday through Friday',
                 CronHuman.describe('*/15 9-17 * * 1-5')
    assert_equal 'At 02:30 PM', CronHuman.describe('30 14 * * *', hour_format: :twelve)
  end

  def test_phrase_compilation
    assert_equal '*/5 * * * *', CronHuman.from_phrase('every 5 minutes')
    assert_equal '30 14 * * *', CronHuman.from_phrase('every day at 14:30')
    assert_equal '0 8 * * 1,5', CronHuman.from_phrase('every monday and friday at 08:00')
    assert_equal '0 0 1 * *', CronHuman.from_phrase('on the 1st of every month at 00:00')
    assert_equal '30 9 * * 1-5', CronHuman.from_phrase('every weekday at 09:30')
    assert_raises(CronHuman::InvalidExpressionError) do
      CronHuman.from_phrase('on the 1th of every month at 00:00')
    end
  end

  def test_next_runs_and_leap_day
    reference = Time.new(2023, 3, 1, 0, 0, 0, '+00:00')
    runs = CronHuman.next_runs('0 0 29 2 *', count: 2, from: reference)
    assert_equal([[2024, 2, 29], [2028, 2, 29]], runs.map { |time| [time.year, time.month, time.day] })
  end

  def test_next_runs_exclude_reference_and_reject_impossible_dates
    reference = Time.new(2024, 1, 1, 9, 0, 0, '+00:00')
    runs = CronHuman.next_runs('0 9 * * *', count: 2, from: reference)
    dates = runs.map { |time| [time.year, time.month, time.day] }
    assert_equal [[2024, 1, 2], [2024, 1, 3]], dates
    assert_raises(CronHuman::InvalidExpressionError) do
      CronHuman.next_runs('0 0 31 2 *', count: 1, from: reference)
    end
  end

  def test_matches_and_overlap_use_cron_day_semantics
    assert CronHuman.matches?('30 9 * * MON', Time.new(2024, 1, 1, 9, 30, 0, '+00:00'))
    refute CronHuman.matches?('30 9 * * MON', Time.new(2024, 1, 2, 9, 30, 0, '+00:00'))
    assert CronHuman.overlap?('0 9 * * 1', '0 9 * * MON')
    refute CronHuman.overlap?('0 9 * * 1', '1 9 * * 1')
    assert CronHuman.overlap?('0 0 1 * MON', '0 0 * * MON')
  end

  def test_cli
    output = StringIO.new
    assert_equal 0, CronHuman::CLI.run(['parse', 'every weekday at 9:30'], output: output)
    assert_equal "30 9 * * 1-5\n", output.string
  end
end
