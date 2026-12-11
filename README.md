# cron_human

[![CI](https://github.com/LukasESO/cron_human/actions/workflows/ci.yml/badge.svg)](https://github.com/LukasESO/cron_human/actions/workflows/ci.yml)
[![Gem Version](https://badge.fury.io/rb/cron_human.svg)](https://rubygems.org/gems/cron_human)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Parse, validate, describe, compile, and schedule standard five-field Cron expressions with **no runtime dependencies**. Requires Ruby 3.1 or later.

## Installation

```ruby
gem "cron_human"
```

## Examples

| Cron | Description | Next execution examples |
| --- | --- | --- |
| `*/15 9-17 * * 1-5` | Every 15 minutes, between 09:00 and 17:59, Monday through Friday | Weekdays at `09:00`, `09:15`, ... |
| `30 9 * * 1-5` | At 09:30, Monday through Friday | Next weekdays at `09:30` |
| `0 0 29 2 *` | At 00:00 on day 29 in February | February 29 in leap years |

## Ruby API

```ruby
require "cron_human"

CronHuman.describe("*/15 9-17 * * 1-5")
# => "Every 15 minutes, between 09:00 and 17:59, Monday through Friday"

CronHuman.describe("30 14 * * *", hour_format: :12)
# => "At 02:30 PM"

CronHuman.from_phrase("every weekday at 09:30")
# => "30 9 * * 1-5"

CronHuman.valid?("@weekdays") # => true
CronHuman.matches?("0 9 * * MON", Time.now)
CronHuman.next_runs("0 9 * * 1-5", count: 5, from: Time.now)
CronHuman.overlap?("0 9 * * MON", "0 9 * * 1")
```

Cron expressions use local calendar fields from the supplied `Time` and preserve its UTC offset in generated results. When both day-of-month and day-of-week are restricted, standard Vixie Cron OR semantics apply. Five-field expressions have minute precision; seconds are ignored by `matches?`.

Supported aliases: `@hourly`, `@daily`, `@weekly`, `@monthly`, `@yearly`, and `@weekdays`. Fields support wildcards, lists, ascending ranges, steps, month names, and weekday names.

## Phrase compiler

The compiler intentionally accepts a small, unambiguous English grammar:

```ruby
CronHuman.from_phrase("every 5 minutes")                         # "*/5 * * * *"
CronHuman.from_phrase("every day at 14:30")                      # "30 14 * * *"
CronHuman.from_phrase("every monday and friday at 08:00")        # "0 8 * * 1,5"
CronHuman.from_phrase("on the 1st of every month at 00:00")      # "0 0 1 * *"
```

## CLI

```sh
cron-human describe "*/15 9-17 * * 1-5"
cron-human next "0 9 * * 1-5" --count 5
cron-human parse "every weekday at 9:30"
cron-human validate "@weekdays"
```

## Development

```sh
bundle install
bundle exec rake test
bundle exec rake rubocop
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution guidelines.
