class ApplicationController < ActionController::API
    before_action :authenticate_user!

    private

    def current_user
        @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]    
    end

    def authenticate_user!
        render json: { error: "Need login"}, status: :unauthorized unless current_user
    end    
end
