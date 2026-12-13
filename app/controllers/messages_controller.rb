# frozen_string_literal: true
class MessagesController < ApplicationController

  def index
    @messages = current_user.messages
    @message = Message.new
    sleep(3)
  end

  def show
    @message = current_user.messages.find_by(id: params[:id])
    redirect_to user_messages_path(user_id: current_user.id) unless @message
  end

  def destroy
    message = Message.where(receiver_id: current_user.id)
                      .or(Message.where(creator_id: current_user.id))
                      .find_by(id: params[:id])

    if message && message.destroy
      flash[:success] = "Your message has been deleted."
      redirect_to user_messages_path(user_id: current_user.id)
    else
      flash[:error] = "Could not delete message."
      redirect_to user_messages_path(user_id: current_user.id)
    end
  end

  def create
    if Message.create(message_params.merge(creator_id: current_user.id))
      respond_to do |format|
        format.html { redirect_to user_messages_path(user_id: current_user.id) }
        format.json { render json: {msg: "success"} }
      end
    else
      respond_to do |format|
        format.html { redirect_to user_messages_path }
        format.json { render json: {msg: "failure"} }
      end
    end
  end

  private

  def message_params
    params.require(:message).permit(:message, :read, :receiver_id)
  end
end
