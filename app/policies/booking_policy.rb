class BookingPolicy < ApplicationPolicy
  def create?
    user.client?
  end

  def destroy?
    record.client == user
  end
end