class FoodEntry < ApplicationRecord
  belongs_to :client, class_name: "User"

  enum :meal_type, { breakfast: "breakfast", lunch: "lunch", dinner: "dinner" }
  validates :recorded_at, presence: true
end