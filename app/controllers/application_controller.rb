class ApplicationController < ActionController::API
    include Pundit::Authorization

    before_action :authenticate_user!
    
    rescue_from Pundit::NotAuthorizedError, with: :forbidden
    
    private

    def current_user
        @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]    
    end

    def authenticate_user!
        render json: { error: "Need login"}, status: :unauthorized unless current_user
    end

    def forbidden
        render json: { error: "Not enough rights" }, status: :forbidden
    end
end
