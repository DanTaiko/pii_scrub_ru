module PiiScrubRu
  # A value computed once per process and rebuilt after the configured time. The first build
  # holds the lock, so every thread waits for a value. A later rebuild runs in the one thread
  # that found the value old, while the other threads keep the old value, so a slow rebuild
  # never stops the requests. A Monitor, not a Mutex, because one cached computation may read
  # another inside its own block.
  module ProcessCache
    @monitor = Monitor.new
    @entries = {}

    class << self
      def fetch(key, ttl: PiiScrubRu.configuration.cache_ttl, &block)
        stale = @monitor.synchronize do
          entry = @entries[key]
          return store(key, block.call) if entry.nil?
          return entry[:value] if fresh?(entry, ttl) || entry[:rebuilding]

          entry[:rebuilding] = true
          entry
        end
        rebuild(key, stale, &block)
      end

      def reset!
        @monitor.synchronize { @entries.clear }
      end

      private

      def rebuild(key, stale)
        value = yield
        @monitor.synchronize { store(key, value) }
      rescue StandardError
        @monitor.synchronize { stale[:rebuilding] = false }
        raise
      end

      def store(key, value)
        @entries[key] = { value: value, at: now, rebuilding: false }
        value
      end

      def fresh?(entry, ttl) = now - entry[:at] < ttl

      def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
