# frozen_string_literal: true
require "fileutils"

class Benefits < ApplicationRecord

  ALLOWED_EXTENSIONS = %w[.pdf .doc .docx .jpg .jpeg .png].freeze

  def self.save(file, backup = false, user_id = nil)
    data_path = Rails.root.join("public", "data")
    data_path = data_path.join(user_id.to_s) unless user_id.nil?
    FileUtils.mkdir_p(data_path)
    safe_name = safe_file_name(file)
    full_file_name = data_path.join(safe_name)
    File.open(full_file_name, "wb+") do |f|
      f.write file.read
    end
    make_backup(file, data_path, full_file_name) if backup == "true"
  end

  def self.make_backup(file, data_path, full_file_name)
    if File.exist?(full_file_name)
      backup_name = "bak#{Time.zone.now.to_i}_#{File.basename(full_file_name)}"
      silence_streams(STDERR) { FileUtils.cp(full_file_name, data_path.join(backup_name)) }
    end
  end

  def self.safe_file_name(file)
    name = File.basename(file.original_filename.to_s)
    extension = File.extname(name).downcase
    if name.empty? || name == "." || name == ".." || name.start_with?(".") ||
       !ALLOWED_EXTENSIONS.include?(extension) ||
       name.match?(/[\x00-\x1f\/\\]/)
      raise ArgumentError, "Invalid file name"
    end
    name
  end

  def self.silence_streams(*streams)
    on_hold = streams.collect { |stream| stream.dup }
    streams.each do |stream|
      stream.reopen(RUBY_PLATFORM =~ /mswin/ ? "NUL:" : "/dev/null")
      stream.sync = true
    end
    yield
  ensure
    streams.each_with_index do |stream, i|
      stream.reopen(on_hold[i])
    end
  end
end
