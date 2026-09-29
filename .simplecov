# Keep local suites and CI collation on the same criteria, without a coverage gate.
SimpleCov.configure do
  enable_coverage :branch
  merging true
end
