# frozen_string_literal: true
class Api::V1::MobileController < Api::V1::UsersController
  before_action :mobile_request?

  def show
    scope = mobile_scope
    return respond_with(nil.to_json) unless scope

    respond_with scope.find(params[:id]).to_json
  end

  def index
    scope = mobile_scope
    respond_with(scope ? scope.to_json : nil.to_json)
  end

  private

  def mobile_scope
    case params[:class].to_s
    when "user", "User"
      User.where(id: @user.id)
    when "retirement", "Retirement"
      Retirement.where(user_id: @user.id)
    when "paid_time_off", "PaidTimeOff"
      PaidTimeOff.where(user_id: @user.id)
    when "work_info", "WorkInfo"
      WorkInfo.where(user_id: @user.id)
    when "performance", "Performance"
      Performance.where(user_id: @user.id)
    when "pay", "Pay"
      Pay.where(user_id: @user.id)
    when "message", "Message", "messages", "Messages"
      Message.where(receiver_id: @user.id)
    when "schedule", "Schedule"
      Schedule.where(user_id: @user.id)
    when "key_management", "KeyManagement"
      KeyManagement.where(user_id: @user.id)
    end
  end

  def mobile_request?
    if session[:mobile_param]
      session[:mobile_param] == "1"
    else
      request.user_agent =~ /ios|android/i
    end
  end
end
