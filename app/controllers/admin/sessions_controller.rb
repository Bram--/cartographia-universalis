# frozen_string_literal: true

class Admin::SessionsController < Admin::BaseController
  skip_before_action :require_login, only: [ :new, :create ]
  layout "admin"

  def new
    if logged_in?
      redirect_to admin_root_path
    end
  end

  def create
    user = AdminUser.find_by(email: params[:email])
    if user&.authenticate(params[:password])
      session[:admin_user_id] = user.id
      redirect_to admin_root_path, notice: "Logged in"
    else
      flash.now[:alert] = "Invalid credentials"
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    session.delete(:admin_user_id)
    redirect_to admin_login_path, notice: "Logged out"
  end
end
