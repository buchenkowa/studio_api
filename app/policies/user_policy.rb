class UserPolicy < ApplicationPolicy
  # можно ли открыть карточку одного пользователя
  def show?
    return true if user.admin?                              # админ — любую
    return true if record == user                           # свою — всегда
    return user.clients.include?(record) if user.trainer?   # тренер — только своих клиентов

    record.trainer?                                         # клиент — любого тренера
  end

  # какие записи вообще можно видеть в списке
  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin?
        scope.all
      elsif user.trainer?
        user.clients
      else
        scope.trainer
      end
    end
  end
end