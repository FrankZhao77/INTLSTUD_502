class HomeController < ApplicationController
  def index
    render plain: "ISA alumni directory\nApplication is running."
  end
end
