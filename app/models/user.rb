class User < ApplicationRecord
  has_secure_password

  has_many :sessions, dependent: :delete_all
  has_many :locations, -> { order(:id) }, dependent: :delete_all

  normalizes :email, with: ->(email) { email.delete("\0").strip.downcase }

  validates :email, presence: true, uniqueness: true, length: { maximum: 254 },
    format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/, allow_blank: true }
  validates :password, length: { minimum: 10 }, allow_blank: true
  validates :password_confirmation, presence: true, on: :create

  # bcrypt can't hash null characters.
  def password=(password)
    super(password&.delete("\0"))
  end
end
