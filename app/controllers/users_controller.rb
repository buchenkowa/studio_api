class UsersController < ApplicationController
    #GET /users

    def index
        users = User.order(:first_name)
        render json: users.map { |u| user_json(u)}
    end

    #GET /users/:id
    def show
        user = User.find(params[:id])
        json = user_json(user)

        if user.trainer?
            json[:clients] = user.clients.map { |c| user_json(c) }
        elsif user.client?
            json[:trainers] = user.trainers.map { |t| user_json(t)}
        end

        render json: json
    end

    private
    
    def user_json(user)
        {
            id: user.id,
            first_name: user.first_name,
            last_name: user.last_name,
            role: user.role            
        }
    end
end