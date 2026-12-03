class ExpensesController < ApplicationController
  include SweepsNotifications

  sweeps_notifications only: :update

  before_action :find_expense, only: [:show, :edit, :update, :destroy]

  def show
    render Records::ShowView.new(detail: Records::Details.for(@expense), context: params[:context], back_path: return_path(fallback: nil))
  end

  def edit
    render Records::EditView.new(expense: @expense, context: params[:context])
  end

  def update
    if @expense.update(expense_attributes(:record))
      turbo_success(Expenses::UpdateView, record: @expense, record_key: :expense, detail_service: Dashboard::ExpensesDetailService)
    else
      turbo_error(Expenses::UpdateView, record: @expense, record_key: :expense)
    end
  end

  def destroy
    @expense.destroy
    turbo_render_list(Dashboard::ExpensesDetailService, Dashboard::ExpensesDetailView)
  end

  private

  def find_expense
    @expense = current_user.expenses.find(params[:id])
  end
end
