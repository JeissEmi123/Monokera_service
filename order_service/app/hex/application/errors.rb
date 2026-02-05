module Application
  module Errors
    class InvalidRequest < StandardError; end
    class CustomerNotFound < StandardError; end
    class DependencyUnavailable < StandardError; end
  end
end

