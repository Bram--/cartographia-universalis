# frozen_string_literal: true

class Admin::ProblemReportsController < Admin::BaseController
  def index
    @problem_reports = ProblemReport.unresolved.order(created_at: :desc)
  end

  def update
    @problem_report = ProblemReport.find(params[:id])

    if @problem_report.update(resolved_at: Time.current)
      redirect_to admin_problem_reports_path, notice: "Problem marked as resolved."
    else
      redirect_to admin_problem_reports_path, alert: "Could not resolve the problem."
    end
  end
end
