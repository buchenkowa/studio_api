class TrainingsController < ApplicationController
    skip_before_action :authenticate_user!, only: [:index, :show]
    
    # GET /trainings
    def index
        trainings = Training.includes(:trainer).order(:starts_at)
        render json: trainings.map { |t| training_json(t) }
    end

    # GET /trainings/:id
    def show
        training = Training.find(params[:id])
        render json: training_json(training)
    end

    # POST /training
    def create
        authorize Training
        training = Training.new(training_params)
        
        if training.save
            render json: training_json(training), status: :created
        else
            render json: { errors: training.errors.full_messages }, status: :unprocessable_entity
        end
    end

    private

    def training_params
        params.require(:training).permit(:title, :starts_at, :duration_minutes, :capacity, :trainer_id)
    end

    def training_json(training)
        {
            id: training.id,
            title: training.title,
            starts_at: training.starts_at,
            duration_minutes: training.duration_minutes,
            capacity: training.capacity,
            free_seats: training.free_seats,
            trainer: { id: training.trainer.id, name: training.trainer.first_name }
        }
    end
end