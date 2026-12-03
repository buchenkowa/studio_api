class ClientProfile < ApplicationRecord
  belongs_to :user

  validates :height_cm, numericality: {greater_than: 0}, allow_nil: true
end