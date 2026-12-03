class ProgressEntry < ApplicationRecord
  belongs_to :client, class_name: "User"
  belongs_to :author, class_name: "User"

  validates :recorded_on, presence: true
  validates :metric, presence: true
  validates :value, presence: true
end
