# app/controllers/admin/trade_nodes_controller.rb
class Admin::TradeNodesController < Admin::BaseController
  before_action :set_trade_node, only: [:edit, :update, :destroy]

  def index
    @trade_nodes = TradeNode.order(:name)

    if params[:search].present?
      @trade_nodes = @trade_nodes.where("trade_nodes.name LIKE ?", "%#{params[:search]}%")
    end

    if params[:maritime].present?
      @trade_nodes = @trade_nodes.where(is_maritime: params[:maritime] == "true")
    end

    @trade_nodes = @trade_nodes.page(params[:page]).per(25)
  end

  def new
    @trade_node = TradeNode.new
  end

  def edit
  end

  def create
    @trade_node = TradeNode.new(trade_node_params)
    if @trade_node.save
      redirect_to admin_trade_nodes_path, notice: "Trade node created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @trade_node.update(trade_node_params)
      redirect_to admin_trade_nodes_path, notice: "Trade node updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @trade_node.destroy
    redirect_to admin_trade_nodes_path, notice: "Trade node deleted."
  end

  private

  def set_trade_node
    @trade_node = TradeNode.find(params[:id])
  end

  def trade_node_params
    params.expect(trade_node: [:name, :is_maritime, :verified_x, :verified_y])
  end
end