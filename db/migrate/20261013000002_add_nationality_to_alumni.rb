class AddNationalityToAlumni < ActiveRecord::Migration[8.1]
  def change
    add_column :alumni, :nationality, :string
  end
end
