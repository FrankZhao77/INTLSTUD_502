class UsersController < ApplicationController
  before_action :require_manager
  before_action :find_user, only: [ :update, :deactivate, :reactivate ]

  def index
    @users = User.order(:last_name, :first_name, :id)
  end

  def update
    change_access({ role: params.require(:user).fetch(:role) }, "User role updated.")
  end

  def deactivate
    change_access({ active: false }, "User deactivated.")
  end

  def reactivate
    change_access({ active: true }, "User reactivated.")
  end

  private

  def require_manager
    render plain: "Not permitted", status: :forbidden unless current_user.manager?
  end

  def find_user
    @user = User.find(params[:id])
  end

  def change_access(attributes, notice)
    if @user.update_access(attributes)
      if @user.id == current_user.id && !@user.active?
        reset_session
        redirect_to login_path, notice: notice, status: :see_other
      elsif @user.id == current_user.id && !@user.manager?
        redirect_to alumni_path, notice: notice, status: :see_other
      else
        redirect_to users_path, notice: notice, status: :see_other
      end
    else
      @users = User.order(:last_name, :first_name, :id)
      flash.now[:alert] = @user.errors.full_messages.to_sentence
      render :index, status: :unprocessable_entity
    end
  end
end
