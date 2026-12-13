# frozen_string_literal: true
class Api::V1::UsersController < ApplicationController
  skip_before_action :authenticated
  before_action :valid_api_token
  before_action :extrapolate_user

  respond_to :json

  def index
    if @user.admin
      respond_with User.all.map { |user| serialize_user(user) }
    else
      respond_with serialize_user(@user)
    end
  end

  def show
    respond_with serialize_user(@user)
  end

  private

  def valid_api_token
    authenticate_or_request_with_http_token do |token, options|
      identify_user(token)
    end
  end

  def identify_user(token = "")
    # We've had issues with URL encoding, etc. causing issues so just to be safe
    # we will go ahead and unescape the user's token
    unescape_token(token)
    match = @clean_token.match(/\A(\d+)-([0-9a-f]{40})\z/i)
    return false unless match

    id = match[1]
    hash = match[2]

    if check_hash(id, hash)
      @verified_user_id = id
      true
    else
      false
    end
  end

  def check_hash(id, hash)
    digest = OpenSSL::Digest::SHA1.hexdigest("#{ACCESS_TOKEN_SALT}:#{id}")
    ActiveSupport::SecurityUtils.secure_compare(hash.to_s.downcase, digest)
  end

  # We had some issues with the token and url encoding...
  # this is an attempt to normalize the data.
  def unescape_token(token = "")
    @clean_token = CGI.unescape(token.to_s)
  end

  # Added a method to make it easy to figure out who the user is.
  def extrapolate_user
    @user = User.find_by_id(@verified_user_id)
  end

  def serialize_user(user)
    user.as_json(except: [:password, :auth_token])
  end
end
