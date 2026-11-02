# Sprint 3 deliverable 1 (UAT US-08, US-14, US-15): ISA agreed at the Sprint 2
# review that every approved person is a "member" who can browse the directory
# and keep their own profile. The separate read-only "isa_member" role and the
# "alumni_student" role are merged into "member"; "manager" is unchanged.
class ConsolidateRolesToMember < ActiveRecord::Migration[8.1]
  def up
    remove_check_constraint :users, name: "users_role_check"
    execute "UPDATE users SET role = 'member' WHERE role IN ('alumni_student', 'isa_member')"
    change_column_default :users, :role, from: "isa_member", to: "member"
    add_check_constraint :users, "role IN ('manager', 'member')", name: "users_role_check"

    remove_check_constraint :access_requests, name: "access_requests_valid_role"
    execute "UPDATE access_requests SET requested_role = 'member'"
    change_column_default :access_requests, :requested_role, from: nil, to: "member"
    add_check_constraint :access_requests, "requested_role = 'member'", name: "access_requests_valid_role"
  end

  # The old alumni/ISA-member split cannot be recovered. Rolling back maps every
  # member to alumni_student, which keeps their ability to edit their own profile.
  def down
    remove_check_constraint :access_requests, name: "access_requests_valid_role"
    change_column_default :access_requests, :requested_role, from: "member", to: nil
    execute "UPDATE access_requests SET requested_role = 'alumni_student'"
    add_check_constraint :access_requests, "requested_role IN ('alumni_student', 'isa_member')",
                         name: "access_requests_valid_role"

    remove_check_constraint :users, name: "users_role_check"
    execute "UPDATE users SET role = 'alumni_student' WHERE role = 'member'"
    change_column_default :users, :role, from: "member", to: "isa_member"
    add_check_constraint :users, "role IN ('manager', 'alumni_student', 'isa_member')", name: "users_role_check"
  end
end
