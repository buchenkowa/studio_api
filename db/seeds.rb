# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

[
  { first_name: "Anna", last_name: "Admin", email: "admin@studio.com", password: "password123", role: "admin" },
  { first_name: "Ivan", last_name: "Ivanov", email: "ivan@studio.com", password: "password123", role: "trainer" },
  { first_name: "Petr", last_name: "Petrov", email: "petr@studio.com", password: "password123", role: "trainer" },
  { first_name: "Luda", last_name: "Luda", email: "luda@studio.com", password: "password123", role: "client" },
  { first_name: "Dasha", last_name: "Dash", email: "dash@studio.com", password: "password123", role: "client" }
].each do |user|
  User.find_or_create_by!(email: user[:email]) do |new_user|
    new_user.assign_attributes(user)
  end
end

ivan = User.find_by!(email: "ivan@studio.com")
petr = User.find_by!(email: "petr@studio.com")
luda = User.find_by!(email: "luda@studio.com")
dasha = User.find_by!(email: "dash@studio.com")

stretching = ivan.trainings.find_or_create_by!(title: "Stretching", starts_at: "2026-12-08 19:00") do |t|
  t.assign_attributes(duration_minutes: 50, capacity: 10)
end

full_body = petr.trainings.find_or_create_by!(title: "Full Body", starts_at: "2026-12-08 20:00") do |t|
  t.assign_attributes(duration_minutes: 50, capacity: 12)
end

dasha.bookings.find_or_create_by!(training: full_body)
luda.bookings.find_or_create_by!(training: stretching)

TrainerClient.find_or_create_by!(trainer: ivan, client: luda)
TrainerClient.find_or_create_by!(trainer: petr, client: dasha)

ClientProfile.find_or_create_by!(user: luda) do |profile|
    profile.assign_attributes(birth_date: '1974-03-22', height_cm: 173)
end

 luda.food_entries.find_or_create_by!(recorded_at: "2026-12-08 08:00", meal_type: "breakfast") do |food|
    food.assign_attributes(calories: 450, protein: 25, fat: 15, carbs: 55, note: "овсянка с ягодами")
 end

 luda.food_entries.find_or_create_by!(recorded_at: "2026-12-08 13:30", meal_type: "lunch") do |food|
  food.assign_attributes(calories: 650, protein: 40, fat: 20, carbs: 70, note: "курица с рисом")
end

luda.progress_entries.find_or_create_by!(recorded_on: "2026-12-01", metric: "вес, кг") do |entry|
  entry.assign_attributes(value: 64.5, author: luda)
end

luda.progress_entries.find_or_create_by!(recorded_on: "2026-12-08", metric: "присед, кг") do |entry|
  entry.assign_attributes(value: 40, author: ivan)
end