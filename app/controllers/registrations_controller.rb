class RegistrationsController < ApplicationController
    skip_before_action :authenticate_user!

    # POST /signup
    def create
        user = User.new(signup_params)
        user.role = "client"
        
        if user.save
            session[:user_id] = user.id
            render json: { id: user.id, first_name: user.first_name, role: user.role }, status: :created
        else
            render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
        end
    end

    private

    def signup_params
        params.require(:user).permit(:first_name, :last_name, :email, :password)
    end
     
end
