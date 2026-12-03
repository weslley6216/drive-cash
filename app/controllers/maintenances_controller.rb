class MaintenancesController < ApplicationController
  include RequiresVehicle
  include SweepsNotifications

  sweeps_notifications

  before_action :find_maintenance, only: %i[edit update destroy]

  def new
    @maintenance = current_user.vehicle.maintenances.new
    render Maintenances::FormView.new(maintenance: @maintenance)
  end

  def create
    @maintenance = current_user.vehicle.maintenances.new(maintenance_params)

    if @maintenance.save
      flash[:notice] = t('maintenances.flash.created')
      respond_with_modal_refresh(html_redirect: vehicle_path)
    else
      flash.now[:alert] = @maintenance.errors.full_messages.to_sentence
      render Maintenances::FormView.new(maintenance: @maintenance), status: :unprocessable_content
    end
  end

  def edit
    render Maintenances::FormView.new(maintenance: @maintenance)
  end

  def update
    if @maintenance.update(maintenance_params)
      flash[:notice] = t('maintenances.flash.updated')
      respond_with_modal_refresh(html_redirect: vehicle_path)
    else
      flash.now[:alert] = @maintenance.errors.full_messages.to_sentence
      render Maintenances::FormView.new(maintenance: @maintenance), status: :unprocessable_content
    end
  end

  def destroy
    @maintenance.destroy
    flash[:notice] = t('maintenances.flash.destroyed')
    respond_with_modal_refresh(html_redirect: vehicle_path)
  end

  private

  def find_maintenance
    @maintenance = current_user.vehicle.maintenances.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    head :not_found
  end

  def maintenance_params
    params.require(:maintenance).permit(:name, :kind, :last_done_km, :interval_km, :estimated_cost)
  end
end
