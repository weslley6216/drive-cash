module Vehicles
  class OdometerPhoto
    MIME_TYPES = %w[image/jpeg image/png image/webp].freeze
    MAX_BYTES = 2.megabytes
    DATA_URL_PATTERN = %r{\Adata:(image/[a-z]+);base64,([A-Za-z0-9+/]+=*)\z}

    attr_reader :mime_type, :base64

    def self.parse(data_url)
      return nil if data_url.blank?

      match = DATA_URL_PATTERN.match(data_url)
      return nil unless match

      mime_type, base64 = match.captures
      return nil unless MIME_TYPES.include?(mime_type)

      bytes = Base64.strict_decode64(base64)
      return nil if bytes.empty? || bytes.bytesize > MAX_BYTES

      new(mime_type: mime_type, base64: base64)
    rescue ArgumentError
      nil
    end

    def initialize(mime_type:, base64:)
      @mime_type = mime_type
      @base64 = base64
    end
    private_class_method :new

    def data_url = "data:#{mime_type};base64,#{base64}"

    def ==(other)
      other.is_a?(self.class) && other.mime_type == mime_type && other.base64 == base64
    end
    alias eql? ==

    def hash = [mime_type, base64].hash
  end
end
