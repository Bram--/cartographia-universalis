# app/controllers/admin/provinces_controller.rb
class Admin::ProvincesController < Admin::BaseController
  before_action :set_province, only: [:show, :edit, :update, :destroy]

  def index
    @provinces = Province.includes(:area, :owner_realm_1444, :owner_realm_1618)
                 .order(:name)

    if params[:search].present?
      @provinces = @provinces.where("provinces.name LIKE ?", "%#{params[:search]}%")
    end

    if params[:area_id].present?
      @provinces = @provinces.where(area_id: params[:area_id])
    end

    @provinces = @provinces.page(params[:page]).per(25)
    @areas = Area.order(:name)
  end

  def show
  end

  def new
    @province = Province.new(area_id: params.dig(:province, :area_id))
    @realm_options = realm_options
  end

  def edit
    @realm_options = realm_options
  end

  def create
    @province = Province.new(province_params)
    if @province.save
      redirect_to admin_provinces_path(page: params[:page]), notice: "Province created successfully."
    else
      @realm_options = realm_options
      render :new, status: :unprocessable_entity
    end
  end

  # Optionally stamp verified_at when coords are set
  def update
    @province = Province.find(params[:id])

    if province_params[:verified_x].present? && province_params[:verified_y].present?
      @province.assign_attributes(province_params.merge(verified_at: Time.current))
    else
      @province.assign_attributes(province_params)
    end

    if @province.save
      redirect_to admin_provinces_path(page: params[:page]), notice: "Province updated."
    else
      @realm_options = realm_options
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @province.destroy
    redirect_to admin_provinces_path, notice: "Province deleted."
  end

  private

  def set_province
    @province = Province.find(params[:id])
  end

  def province_params
    params.expect(province: [
      :name, :area_id, :realm_id, :province_size_1444, :province_size_1618,
      :has_port, :verified_x, :verified_y, :owner_realm_1444_id,
      :owner_realm_1618_id, :is_island_province, :is_gold_province
    ])
  end

  def realm_options
    Rails.cache.fetch("admin/realm_options_v1", expires_in: 12.hours) do
      Realm.order(:name)
      .with_attached_shield_image
      .includes(shield_image_attachment: { blob: :variant_records })
      .map do |realm|
        [
          realm.name,
          realm.id,
          { data: { shield: helpers.realm_shield_base64(realm, :thumb), } }
        ]
      end
    end
  end
end
