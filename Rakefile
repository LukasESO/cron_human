# frozen_string_literal: true

require 'rake/testtask'

Rake::TestTask.new(:test) do |task|
  task.libs << 'lib'
  task.pattern = 'test/**/*_test.rb'
end

desc 'Run RuboCop'
task :rubocop do
  sh 'bundle exec rubocop'
end

task default: %i[test rubocop]
