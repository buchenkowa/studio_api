class User < ApplicationRecord
    has_secure_password

    enum :role, { admin: "admin", trainer: "trainer", client: "client" }
    normalizes :email, with: ->(email) { email.strip.downcase }
    
    # --- когда пользователь — клиент ---
    has_one  :client_profile
    has_many :bookings, foreign_key: :client_id
    has_many :booked_trainings, through: :bookings, source: :training
    has_many :trainer_links, class_name: "TrainerClient", foreign_key: :client_id
    has_many :trainers, through: :trainer_links, source: :trainer
    has_many :food_entries, foreign_key: :client_id
    has_many :progress_entries, foreign_key: :client_id

    # --- когда пользователь — тренер ---
    has_many :trainings, foreign_key: :trainer_id
    has_many :client_links, class_name: "TrainerClient", foreign_key: :trainer_id
    has_many :clients, through: :client_links, source: :client

    # --- любой пользователь как автор записей прогресса ---
    has_many :authored_progress_entries, class_name: "ProgressEntry", foreign_key: :author_id

    validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true
    validates :first_name, presence: true
end
