# app/controllers/admin/religions_controller.rb
class Admin::ReligionsController < Admin::BaseController
  before_action :set_religion, only: [:show, :edit, :update, :destroy]

  def index
    @religions = Religion.order(:group, :name)

    if params[:search].present?
      @religions = @religions.where("religions.name LIKE ?", "%#{params[:search]}%")
    end

    if params[:group].present?
      @religions = @religions.where(group: params[:group])
    end

    @groups = Religion.distinct.where.not(group: [nil, ""]).order(:group).pluck(:group)
    @religions = @religions.page(params[:page]).per(25)
  end

  def show
  end

  def new
    @religion = Religion.new
  end

  def edit
  end

  def create
    @religion = Religion.new(religion_params)
    if @religion.save
      redirect_to admin_religions_path, notice: "Religion created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @religion.update(religion_params)
      redirect_to admin_religions_path, notice: "Religion updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @religion.destroy
    redirect_to admin_religions_path, notice: "Religion deleted."
  end

  private

  def set_religion
    @religion = Religion.find(params[:id])
  end

  def religion_params
    params.expect(religion: [:name, :group, :color, :icon_image])
  end
end
