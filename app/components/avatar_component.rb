class AvatarComponent < ApplicationComponent
  def initialize(user:, size_classes:)
    @user = user
    @size_classes = size_classes
  end

  def view_template
    if @user.avatar.attached?
      img(src: helpers.rails_blob_path(@user.avatar, only_path: true), alt: '', class: "#{@size_classes} rounded-full object-cover")
    else
      div(class: "#{@size_classes} rounded-full bg-blue-600 text-white flex items-center justify-center") do
        plain initial
      end
    end
  end

  private

  def initial = @user.name.to_s.strip[0]&.upcase || '?'
end
