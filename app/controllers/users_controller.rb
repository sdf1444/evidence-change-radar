class UsersController < ApplicationController
  before_action :require_administrator!
  before_action :set_user, only: %i[edit update]

  def index
    @users = User.order(:name)
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    if @user.save
      AuditEvent.create!(actor: current_user, action: "user_created", auditable: @user, details: { role: @user.role })
      redirect_to users_path, notice: "User created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    previous_role = @user.role
    if @user.update(user_params)
      if previous_role != @user.role
        AuditEvent.create!(
          actor: current_user,
          action: "user_role_changed",
          auditable: @user,
          details: { from: previous_role, to: @user.role }
        )
      end
      redirect_to users_path, notice: "User updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    permitted = params.expect(user: %i[name email role password password_confirmation])
    if permitted[:password].blank?
      permitted.delete(:password)
      permitted.delete(:password_confirmation)
    end
    permitted
  end
end
