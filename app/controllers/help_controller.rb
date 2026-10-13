# AI-assisted code. Tool: Claude Code running Claude Opus 5.5, 2026-10-11.
# Prompt (summarized): using the team's "User Quick Guide — ISA Members and
#   Alumni" documentation as the starting point, add an in-app user and
#   administration guide plus small "?" help buttons beside each feature so
#   users can find out what every control does.
# Response: this controller and app/views/help/show.html.erb (the guide), the
#   help_tip helper and its Stimulus controller (the "?" buttons), the help
#   tips placed in the existing views, and test/integration/help_test.rb.
# Reviewed, tested and edited by the INTLSTUD_502 team; see README, "AI and LLM Disclaimer".

class HelpController < ApplicationController
  # The guide holds no directory data, and people who cannot sign in need it most.
  skip_before_action :require_login

  def show
  end
end
