class BookingsController < ApplicationController
    #POST /booking
    def create
        authorize Booking
        booking = current_user.bookings.new(training_id: params.require(:training_id))
        
        if booking.save
            render json: booking_json(booking), status: :created
        else
            render json: { errors: booking.errors.full_messages }, status: :unprocessable_entity
        end
    end

    #DELETE /destroy
    def destroy        
        booking = Booking.find(params[:id])
        authorize booking
        
        booking.update!(status: "cancelled")
        render json: booking_json(booking)
    end

    private

    def booking_json(booking)
        { id: booking.id, training_id: booking.training_id, status: booking.status }
    end
end