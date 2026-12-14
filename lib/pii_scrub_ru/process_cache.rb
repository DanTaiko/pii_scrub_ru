module PiiScrubRu
  # A value computed once per process and rebuilt after the configured time. The first build
  # holds the lock, so every thread waits for a value. A later rebuild runs in the one thread
  # that found the value old, while the other threads keep the old value, so a slow rebuild
  # never stops the requests. A Monitor, not a Mutex, because one cached computation may read
  # another inside its own block.
  #
  # Every `reset!` starts a new generation: a rebuild that began before the reset finishes
  # without storing, so a value built from the old configuration never replaces a newer one.
  module ProcessCache
    @monitor = Monitor.new
    @entries = {}
    @generation = 0

    class << self
      def fetch(key, ttl: PiiScrubRu.configuration.cache_ttl, &block)
        stale, generation = @monitor.synchronize do
          entry = @entries[key]
          return store(key, block.call) if entry.nil?
          return entry[:value] if fresh?(entry, ttl) || entry[:rebuilding]

          entry[:rebuilding] = true
          [ entry, @generation ]
        end
        rebuild(key, stale, generation, &block)
      end

      def reset!
        @monitor.synchronize do
          @entries.clear
          @generation += 1
        end
      end

      private

      # The flag is cleared in `ensure`, not in `rescue`, because a killed thread or a timeout
      # raises no StandardError; a flag left set would serve the old value for good.
      def rebuild(key, stale, generation)
        stored = false
        value = yield
        @monitor.synchronize do
          store(key, value) if generation == @generation
          stored = true
        end
        value
      ensure
        @monitor.synchronize { stale[:rebuilding] = false } unless stored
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
