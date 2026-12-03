class TrainerClient < ApplicationRecord
  belongs_to :trainer, class_name: "User"
  belongs_to :client, class_name: "User"

  validates :client_id, uniqueness: {scope: :trainer_id}
end