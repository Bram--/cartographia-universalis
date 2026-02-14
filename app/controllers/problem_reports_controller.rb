# frozen_string_literal: true

class ProblemReportsController < ApplicationController
  def create
    @problem_report = ProblemReport.new(problem_report_params)

    if @problem_report.save
      render turbo_stream: turbo_stream.append("notifications", partial: "shared/toast", locals: { message: "Report submitted!" })
    else
      render turbo_stream: turbo_stream.replace("problem_report_form", partial: "problem_reports/form", locals: { report: @problem_report }), status: :unprocessable_entity
    end
  end

  private

  def problem_report_params
    params.require(:problem_report).permit(:reported_type, :era, :description)
  end
end
