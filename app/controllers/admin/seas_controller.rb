# app/controllers/admin/seas_controller.rb
class Admin::SeasController < Admin::BaseController
  def index
    @seas = Sea.order(:name).page(params[:page]).per(25)
  end

  def new
    @sea = Sea.new
  end

  def edit
    @sea = Sea.find(params[:id])
  end

  def create
    @sea = Sea.new(sea_params)
    if @sea.save
      redirect_to admin_seas_path, notice: "Sea zone created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @sea = Sea.find(params[:id])
    if @sea.update(sea_params)
      redirect_to admin_seas_path, notice: "Sea zone updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @sea = Sea.find(params[:id])
    @sea.destroy
    redirect_to admin_seas_path, notice: "Sea zone deleted."
  end

  private

  def sea_params
    params.require(:sea).permit(:name, :trade_protection_slots, :verified_x, :verified_y)
  end
end