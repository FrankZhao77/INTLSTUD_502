class User < ApplicationRecord
  has_secure_password

  enum :role, { manager: "manager", alumni_student: "alumni_student", isa_member: "isa_member" },
       default: :isa_member, validate: true

  has_one :alumnus, dependent: :nullify
  has_many :created_alumni, class_name: "Alumnus", foreign_key: :created_by_user_id,
                            inverse_of: :created_by_user, dependent: :restrict_with_error
  has_many :updated_alumni, class_name: "Alumnus", foreign_key: :updated_by_user_id,
                            inverse_of: :updated_by_user, dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :first_name, :last_name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
end
