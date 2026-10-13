# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

# Keep local suites and CI collation on the same criteria, without a coverage gate.
SimpleCov.configure do
  enable_coverage :branch
  merging true
end
