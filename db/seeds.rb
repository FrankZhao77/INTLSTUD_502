# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

raise "Demo seeds are only available in development and test" unless Rails.env.development? || Rails.env.test?

accounts = {
  manager: [ ENV.fetch("SEED_MANAGER_EMAIL", "manager@example.com"), "Maria", "Manager" ],
  member: [ ENV.fetch("SEED_ALUMNI_EMAIL", "alum@example.com"), "Amir", "Alum" ],
  unlinked_member: [ ENV.fetch("SEED_MEMBER_EMAIL", "member@example.com"), "Ines", "Member" ]
}.each_with_object({}) do |(key, (email, first_name, last_name)), users|
  users[key] = User.find_or_create_by!(email: email.strip.downcase) do |user|
    user.first_name = first_name
    user.last_name = last_name
    user.role = key == :manager ? :manager : :member
  end
end

manager = accounts.fetch(:manager)
[
  [ "Amir", "Alum", 2024, accounts.fetch(:member) ],
  [ "Nadia", "Nameonly", nil, nil ],
  [ "Sofia", "Rivera", 2022, nil ]
].each do |first_name, last_name, year, user|
  Alumnus.find_or_create_by!(first_name: first_name, last_name: last_name) do |alumnus|
    alumnus.graduation_year = year
    alumnus.user = user
    alumnus.created_by_user = manager
    alumnus.updated_by_user = manager
  end
end

amir = Alumnus.find_by!(user: accounts.fetch(:member))
amir.contact_methods.find_or_create_by!(contact_type: "email", contact_value: accounts.fetch(:member).email)
amir.contact_methods.find_or_create_by!(contact_type: "phone", contact_value: "979-555-0100")
position = IsaPosition.find_or_create_by!(title: "Treasurer")
amir.alumni_positions.find_or_create_by!(isa_position: position, start_year: 2021, end_year: 2022)
