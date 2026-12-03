# frozen_string_literal: true

require 'faraday'

module RustRadio
  # Updates TuneIn status
  class TuneIn
    # A missing config section disables TuneIn, with a warning, so the radio
    # still starts.
    def initialize(config)
      unless config
        RustRadio.logger.warn("No 'tune_in' section in the config, not updating TuneIn.")
        config = { 'disabled' => true }
      end
      @disabled = config['disabled']
      @station_id = config['station_id']
      @partner_id = config['partner_id']
      @partner_key = config['partner_key']
    end

    # Update in a new thread, to prevent blocking the streaming of data. The
    # thread's value is whether the update worked.
    def tune_in(title, artist, album)
      return if @disabled

      Thread.new do
        response = connection.get('/Playing.ashx', id: @station_id, partnerId: @partner_id,
                                                   partnerKey: @partner_key, title:, artist:, album:)
        next true if response.success?

        RustRadio.logger.error("TuneIn update failed (#{response.status}): #{response.body.to_s.strip}")
        false
      rescue Faraday::Error => e
        RustRadio.logger.error("TuneIn update failed: #{e.message}")
        false
      end
    end

    def song_update(song)
      info = song.info
      tune_in(info[:title], info[:artist], info[:album])
    end

    private

    def connection
      Faraday.new(url: 'https://air.radiotime.com') do |faraday|
        faraday.adapter Faraday.default_adapter
      end
    end
  end
end
