class MyProfilesController < AlumniController
  before_action :require_member
  skip_before_action :require_manager, only: :create

  def show
    @profile = Alumnus.find_by(user_id: current_user.id)
    return redirect_to alumnus_path(@profile) if @profile && !@profile.removed?

    first_name, last_name = if session[:google_name].present?
      session[:google_name].split(" ", 2)
    else
      [ current_user.first_name, current_user.last_name ]
    end
    @alumnus = Alumnus.new(first_name: first_name, last_name: last_name.to_s, user: current_user)
    @alumnus.contact_methods.build(contact_type: "email", contact_value: current_user.email)
    prepare_form
  end

  def create
    current_user.with_lock do
      # with_lock reloads the account, so authorization and ownership use its
      # current state even when another request changed it while we waited.
      unless eligible_for_profile?
        render "alumni/forbidden", status: :forbidden
        next
      end

      @profile = Alumnus.find_by(user_id: current_user.id)
      if @profile
        if @profile.removed?
          render "alumni/forbidden", status: :conflict
        else
          redirect_to alumnus_path(@profile), status: :see_other
        end
        next
      end

      @alumnus = Alumnus.new(alumnus_params)
      @alumnus.user = current_user
      @alumnus.created_by_user = current_user
      @alumnus.updated_by_user = current_user
      if @alumnus.save
        redirect_to alumnus_path(@alumnus), notice: "Your profile was created.", status: :see_other
      else
        prepare_form
        render :show, status: :unprocessable_entity
      end
    end
  end

  private

  def eligible_for_profile?
    current_user.login_allowed? && !current_user.public_test_account? && current_user.member? && !current_user.manager?
  end

  def require_member
    render "alumni/forbidden", status: :forbidden unless eligible_for_profile?
  end
end
