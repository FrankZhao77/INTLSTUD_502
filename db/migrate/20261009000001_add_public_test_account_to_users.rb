class AddPublicTestAccountToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :public_test_account, :boolean, default: false, null: false
  end
end
