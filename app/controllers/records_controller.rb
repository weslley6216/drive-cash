class RecordsController < ApplicationController
  include RecordCreateNotice
  include SweepsNotifications

  sweeps_notifications only: :create

  def new
    render new_view(type: params[:type].presence || 'earning', date: Records::RequestedDate.call(params[:date]))
  end

  def create
    builder = RecordParams::RECORD_BUILDERS[params[:type]]
    return head :bad_request unless builder

    result = send(builder[:create], :record)
    if result.success?
      redirect_to root_path, notice: send(builder[:notice], result)
    else
      render new_view(type: params[:type], builder[:record_key] => result.public_send(builder[:record_key])),
             status: :unprocessable_content
    end
  end

  private

  def new_view(type:, earning: nil, expense: nil, date: Date.current)
    Records::NewView.new(
      type:          type,
      earning:       earning || Earning.new(date: date),
      expense:       expense || Expense.new(date: date),
      context:       params[:context],
      active_vendor: Vehicles::ActiveTankVendor.new(user: current_user).call.to_s,
      tank:          Vehicles::TankBalanceService.new(user: current_user).call
    )
  end
end
