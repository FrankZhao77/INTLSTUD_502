module UatWorkspacesHelper
  def uat_checklist
    @uat_checklist ||= YAML.safe_load_file(Rails.root.join("config/uat_checklist.yml"))
  end

  def uat_linked_profile
    @uat_linked_profile ||= User.find_by!(email: UatWorkspace.identities.fetch("alumni").fetch(:email)).alumnus
  end
end
