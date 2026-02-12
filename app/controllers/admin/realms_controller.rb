# app/controllers/admin/realms_controller.rb
class Admin::RealmsController < Admin::BaseController
  before_action :set_realm, only: [:show, :edit, :update, :destroy]

  def index
    @realms = Realm.order(:name).includes(
      :capital_area,
      :provinces_1444,
      :provinces_1618,
      shield_image_attachment: {
        blob: {
          variant_records: {
            image_attachment: :blob
          }
        }
      }
    )

    if params[:search].present?
      @realms = @realms.where("realms.name LIKE ?", "%#{params[:search]}%")
    end

    @realms = @realms.page(params[:page]).per(25)
  end

  def show
  end

  def new
    @realm = Realm.new
  end

  def edit
  end

  def create
    @realm = Realm.new(realm_params)
    if @realm.save
      # Redirect back to the index, preserving the page if it was passed
      redirect_to admin_realms_path(page: params[:page]), notice: "Realm created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @realm.update(realm_params)
      # Redirect back to the specific page of the index
      redirect_to admin_realms_path(page: params[:page]), notice: "Realm updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @realm.destroy
    redirect_to admin_realms_path(page: params[:page]), notice: "Realm deleted."
  end

  private

  def set_realm
    @realm = Realm.find(params[:id])
  end

  def realm_params
    # Note: Ensure :page is NOT in realm_params, as it's a top-level param, not a model attribute
    params.expect(realm: [:name, :color, :capital_area_id, :shield_image, :shield_image_url])
  end
end