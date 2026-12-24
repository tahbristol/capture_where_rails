class CreateLocations < ActiveRecord::Migration[8.1]
  def change
    create_table :locations do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.text :address, null: false
      t.string :note, null: false, default: "", limit: 255
      # Empty for locations brought over from before the app recorded them.
      t.float :latitude
      t.float :longitude
      t.timestamps
    end
  end
end
