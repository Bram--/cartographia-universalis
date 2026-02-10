# app/controllers/admin/areas_controller.rb
class Admin::AreasController < Admin::BaseController
  before_action :set_area, only: [:show, :edit, :update, :destroy]

  def index
    @areas = Area.includes(:religion_1444, :religion_1618, :provinces)
             .order(:name)

    if params[:search].present?
      @areas = @areas.where("areas.name LIKE ?", "%#{params[:search]}%")
    end

    if params[:religion_1444_id].present?
      @areas = @areas.where(religion_1444_id: params[:religion_1444_id])
    end

    if params[:religion_1618_id].present?
      @areas = @areas.where(religion_1618_id: params[:religion_1618_id])
    end

    @areas = @areas.page(params[:page]).per(25)
    @religions = Religion.order(:name)
  end

  def show
  end

  def new
    @area = Area.new
  end

  def edit
  end

  def update
    @area = Area.find(params[:id])
    @area.assign_attributes(area_params)
    parse_polygon_coordinates

    if @area.save
      redirect_to admin_areas_path, notice: "Area updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def create
    @area = Area.new(area_params)
    parse_polygon_coordinates

    if @area.save
      redirect_to admin_areas_path, notice: "Area created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @area.destroy
    redirect_to admin_areas_path, notice: "Area deleted."
  end

  private

  def set_area
    @area = Area.find(params[:id])
  end

  def area_params
    params.require(:area).permit(
      :name, :religion_1444_id, :religion_1618_id, :polygon_coordinates, :is_electoral_area
    )
  end

  def parse_polygon_coordinates
    raw = params[:area][:polygon_coordinates]
    if raw.present?
      @area.polygon_coordinates = JSON.parse(raw)
    else
      @area.polygon_coordinates = nil
    end
  rescue JSON::ParserError
    @area.polygon_coordinates = nil
  end
end