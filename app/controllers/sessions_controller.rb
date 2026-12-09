class SessionsController < ApplicationController
    skip_before_action :authenticate_user!, only: :create

    # POST /login
    def create
        user = User.find_by(email: params[:email])
        
        if user&.authenticate(params[:password])
            reset_session
            session[:user_id] = user.id
            render json: { id: user.id, first_name: user.first_name, role: user.role }
        else
            render json: { error: "Invalid email or password" }, status: :unauthorized
        end
    end

    # DELETE /logout
    def destroy
        reset_session
        head :no_content
    end

    # GET /me
    def show
        render json: { id: current_user.id, first_name: current_user.first_name, role: current_user.role }
    end
end
