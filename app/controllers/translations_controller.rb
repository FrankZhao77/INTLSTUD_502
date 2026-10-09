require "net/http"
require "json"

class TranslationsController < ApplicationController
    skip_before_action :require_login, only: :create

    LANGUAGES = %w[es fr de pt ar hi zh-CN ja ko].freeze

    RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

    rate_limit to: 60,
        within: 1.minute,
        store: RATE_LIMIT_STORE,
        only: :create,
        with: -> {
            render json: { error: "Rate limit exceeded. Please try again later." }, status: :too_many_requests
        }

        def create
            language = params[:language]
            texts = params[:texts]

        # Limit languages and size of request
        valid = LANGUAGES.include?(language) && texts.is_a?(Array) && texts.length.between?(1, 100) &&
            texts.all? { |text| text.is_a?(String) } &&
            texts.sum(&:length) <= 5_000

        unless valid
            return render json: { error: "Invalid request. Please check the parameters." }, status: :bad_request
        end

        key = ENV["GOOGLE_TRANSLATE_API_KEY"]

        if key.blank?
            return render json: { error: "Translation service is not configured." }, status: :service_unavailable
        end

        uri = URI("https://translation.googleapis.com/language/translate/v2")
        uri.query = URI.encode_www_form(key: key)

        request = Net::HTTP::Post.new(uri)
        request["Content-Type"] = "application/json"
        request.body = {
            q: texts,
            source: "en",
            target: language,
            format: "text"
        }.to_json

        response = Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: true,
        open_timeout: 5,
        read_timeout: 15
        ) do |http|
        http.request(request)
        end

        unless response.is_a?(Net::HTTPSuccess)
        return render json: { error: "Google translation is unavailable." },
                        status: :bad_gateway
        end

        translations = JSON.parse(response.body)
                        .fetch("data")
                        .fetch("translations")
                        .map { |item| item.fetch("translatedText") }

        unless translations.length == texts.length
        raise TypeError, "Unexpected translation response"
        end

        render json: { translations: translations }
    rescue StandardError => error
        # Avoid logging page text, API keys, or Google's response body.
        Rails.logger.warn("Translation failed: #{error.class}")

        render json: { error: "Translation is temporarily unavailable." },
            status: :bad_gateway
    end
end
