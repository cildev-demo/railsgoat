# frozen_string_literal: true
class BenefitFormsController < ApplicationController

  def index
    @benefits = Benefits.new
    load_uploaded_files
  end

  def download
    requested = params[:name].to_s
    file = nil

    if requested == "public/docs/Health_n_Stuff.pdf"
      file = Rails.root.join("public", "docs", "Health_n_Stuff.pdf")
    elsif requested == "public/docs/Dental_n_Stuff.pdf"
      file = Rails.root.join("public", "docs", "Dental_n_Stuff.pdf")
    elsif requested.start_with?("public/data/")
      data_dir = user_data_dir
      basename = File.basename(requested)
      if Dir.exist?(data_dir)
        safe_name = Dir.children(data_dir).find { |entry| entry == basename && entry != ".gitkeep" }
        candidate = data_dir.join(safe_name) if safe_name
        file = candidate if candidate && File.file?(candidate)
      end
    end

    if file
      send_file file, disposition: "attachment"
    else
      redirect_to user_benefit_forms_path(user_id: current_user.id)
    end
  rescue StandardError
    redirect_to user_benefit_forms_path(user_id: current_user.id)
  end

  def redirect_to_benefit_forms
    flash[:info] = "Please use the upload form below to upload files"
    redirect_to user_benefit_forms_path(user_id: current_user.id)
  end

  def upload
    file = params[:benefits][:upload]

    if file.nil?
      flash.now[:error] = "Please select a file to upload"
      @benefits = Benefits.new
      load_uploaded_files
      render :index
      return
    end

    # Validate file type
    allowed_extensions = %w[.pdf .doc .docx .jpg .jpeg .png]
    file_extension = File.extname(file.original_filename).downcase

    unless allowed_extensions.include?(file_extension)
      flash.now[:error] = "Invalid file type. Accepted formats: PDF, DOC, DOCX, JPG, PNG. You uploaded: #{file_extension}"
      @benefits = Benefits.new
      load_uploaded_files
      render :index
      return
    end

    # Validate file size (10MB max)
    max_size = 10.megabytes
    if file.size > max_size
      flash.now[:error] = "File too large. Maximum size: 10MB. Your file: #{(file.size / 1.megabyte.to_f).round(2)}MB"
      @benefits = Benefits.new
      load_uploaded_files
      render :index
      return
    end

    begin
      Benefits.save(file, params[:benefits][:backup], current_user.id)
      flash[:success] = "File '#{file.original_filename}' uploaded successfully!"
    rescue StandardError
      flash[:error] = "Failed to upload file. Please try again."
    end

    redirect_to user_benefit_forms_path(user_id: current_user.id)
  end

  private

  def user_data_dir
    Rails.root.join("public", "data", current_user.id.to_s)
  end

  def load_uploaded_files
    data_path = user_data_dir
    @uploaded_files = if Dir.exist?(data_path)
      Dir.glob("#{data_path}/*").reject { |f| File.directory?(f) || File.basename(f) == '.gitkeep' }.map do |file|
        {
          name: File.basename(file),
          size: File.size(file),
          modified: File.mtime(file)
        }
      end.sort_by { |f| f[:modified] }.reverse
    else
      []
    end
  end

end
