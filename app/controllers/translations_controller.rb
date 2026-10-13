require "net/http"
require "json"
require "digest"

class TranslationsController < ApplicationController
    skip_before_action :require_login, only: :create

    RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new
    TRANSLATION_CACHE = ActiveSupport::Cache::MemoryStore.new(size: 16.megabytes, expires_in: 24.hours)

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
        valid = Rails.configuration.x.translation_languages.key?(language) && texts.is_a?(Array) && texts.length.between?(1, 100) &&
            texts.all? { |text| text.is_a?(String) } &&
            texts.sum(&:length) <= 5_000

        unless valid
            return render json: { error: "Invalid request. Please check the parameters." }, status: :bad_request
        end

        key = ENV["GOOGLE_TRANSLATE_API_KEY"]

        if key.blank?
            return render json: { error: "Translation service is not configured." }, status: :service_unavailable
        end

        cache_keys = texts.map { |text| "translation:v1:en:#{language}:#{Digest::SHA256.hexdigest(text)}" }
        cached = TRANSLATION_CACHE.read_multi(*cache_keys)
        missing = texts.zip(cache_keys).to_h.reject { |_text, cache_key| cached.key?(cache_key) }

        if missing.empty?
            return render json: { translations: cache_keys.map { |cache_key| cached.fetch(cache_key) } }
        end

        uri = URI("https://translation.googleapis.com/language/translate/v2")
        uri.query = URI.encode_www_form(key: key)

        request = Net::HTTP::Post.new(uri)
        request["Content-Type"] = "application/json"
        request.body = {
            q: missing.keys,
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

        unless translations.length == missing.length && translations.all? { |text| text.is_a?(String) }
        raise TypeError, "Unexpected translation response"
        end

        fresh = missing.values.zip(translations).to_h
        TRANSLATION_CACHE.write_multi(fresh)
        cached.merge!(fresh)

        render json: { translations: cache_keys.map { |cache_key| cached.fetch(cache_key) } }
    rescue StandardError => error
        # Avoid logging page text, API keys, or Google's response body.
        Rails.logger.warn("Translation failed: #{error.class}")

        render json: { error: "Translation is temporarily unavailable." },
            status: :bad_gateway
    end
end
