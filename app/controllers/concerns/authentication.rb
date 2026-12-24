module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_login
  end

  class_methods do
    def allow_anonymous(**options)
      skip_before_action :require_login, **options
    end
  end

  private
    def logged_in?
      Current.session ||= Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    end

    def require_login
      redirect_to login_path, notice: "Please log in first.", status: :see_other unless logged_in?
    end

    def redirect_if_logged_in
      redirect_to locations_path, status: :see_other if logged_in?
    end

    def log_in(user)
      reset_session
      Current.session = user.sessions.create!
      cookies.signed[:session_id] = { value: Current.session.id, httponly: true, same_site: :lax }
    end

    def log_out
      Current.session.destroy!
      cookies.delete(:session_id)
      reset_session
    end
end
