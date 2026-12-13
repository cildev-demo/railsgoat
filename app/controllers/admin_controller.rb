# frozen_string_literal: true
class AdminController < ApplicationController
  before_action :administrative
  skip_before_action :has_info

  def dashboard
  end

  def analytics
    fields = if params[:field].nil?
               '*'
             else
               requested = params[:field]
               columns = []
               if requested.respond_to?(:key?)
                 columns << 'ip_address' if requested.key?('ip_address')
                 columns << 'referrer' if requested.key?('referrer')
                 columns << 'user_agent' if requested.key?('user_agent')
               end
               columns.empty? ? '*' : columns.join(',')
             end

    if params[:ip]
      @analytics = Analytics.hits_by_ip(params[:ip], fields)
    else
      @analytics = Analytics.all
    end
  end

  def get_all_users
    @users = User.all
  end

  def get_user
    @user = User.find_by_id(params[:admin_id].to_s)
    arr = ['true', 'false']
    @admin_select = @user.admin ? arr : arr.reverse
  end

  def update_user
    user = User.find_by_id(params[:admin_id])
    if user
      user_params = permitted_user_params

      # Filter out password fields if blank to avoid validation errors
      filtered_params = user_params.reject { |k, v| %w[password password_confirmation].include?(k.to_s) && v.blank? }

      user.update(filtered_params)
      user.save!
      flash[:success] = 'User updated successfully'
      redirect_to admin_get_all_users_path(current_user.id)
    else
      flash[:error] = 'User not found'
      redirect_to admin_get_all_users_path(current_user.id)
    end
  end

  def delete_user
    user = User.find_by(id: params[:admin_id])
    if user && !(current_user.id == user.id)
      # Call destroy here so that all association records w/ id are destroyed as well
      # Example user.retirement records would be destroyed
      user.destroy
      flash[:success] = 'User deleted successfully'
    else
      flash[:error] = 'Cannot delete this user'
    end
    redirect_to admin_get_all_users_path(current_user.id)
  end

  private

  def permitted_user_params
    permitted = [:email, :first_name, :last_name, :password, :password_confirmation]
    permitted << :admin if current_user&.admin
    submitted = params[:user]
    return {} unless submitted.respond_to?(:permit)
    submitted.permit(*permitted).to_h
  end

  def custom_fields
    columns = []
    return columns unless params[:field].respond_to?(:key?)
    columns << 'ip_address' if params[:field].key?('ip_address')
    columns << 'referrer' if params[:field].key?('referrer')
    columns << 'user_agent' if params[:field].key?('user_agent')
    columns
  end
  helper_method :custom_fields
end
