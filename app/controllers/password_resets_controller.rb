# frozen_string_literal: true
class PasswordResetsController < ApplicationController
  skip_before_action :authenticated

  RESET_TOKEN_TTL = 30.minutes

  def reset_password
    user = user_from_reset_token(params[:user])

    if user && params[:password] && params[:confirm_password] && params[:password] == params[:confirm_password]
      user.password = params[:password]
      user.save!
      flash[:success] = "Your password has been reset please login"
      redirect_to :login
    else
      flash[:error] = "Error resetting your password. Please try again."
      redirect_to :login
    end
  end

  def confirm_token
    if !params[:token].nil? && is_valid?(params[:token])
      @reset_token = params[:token]
      flash[:success] = "Password reset token confirmed! Please create a new password."
      render "password_resets/reset_password"
    else
      flash[:error] = "Invalid password reset token. Please try again."
      redirect_to :login
    end
  end

  def send_forgot_password
    @user = User.find_by_email(params[:email]) unless params[:email].nil?

    if @user && password_reset_mailer(@user)
      flash[:success] = "Password reset email sent to #{params[:email]}"
      redirect_to :login
    else
      flash[:error] = "There was an issue sending password reset email to #{params[:email]}".html_safe unless params[:email].nil?
    end
  end

  private

  def password_reset_mailer(user)
    token = generate_token(user.id, user.email)
    UserMailer.forgot_password(user.email, token).deliver
  end

  def generate_token(id, _email)
    payload = "#{id}:#{SecureRandom.hex(32)}:#{Time.current.to_i}"
    signature = OpenSSL::HMAC.hexdigest("SHA256", reset_secret, payload)
    Base64.urlsafe_encode64("#{payload}:#{signature}", padding: false)
  end

  def is_valid?(token)
    @user = user_from_reset_token(token)
    !@user.nil?
  end

  def user_from_reset_token(token)
    decoded = Base64.urlsafe_decode64(token.to_s)
    id, nonce, issued_at, signature = decoded.split(":", 4)
    return nil if id.blank? || nonce.blank? || issued_at.blank? || signature.blank?

    payload = "#{id}:#{nonce}:#{issued_at}"
    expected = OpenSSL::HMAC.hexdigest("SHA256", reset_secret, payload)
    return nil unless ActiveSupport::SecurityUtils.secure_compare(expected, signature)
    return nil if Time.at(issued_at.to_i) < RESET_TOKEN_TTL.ago

    User.find_by(id: id)
  rescue ArgumentError, TypeError
    nil
  end

  def reset_secret
    Rails.application.secret_key_base
  end
end
