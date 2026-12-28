# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Tools
        # Reads dates and times from strings for `format:` and `cast:`, so that both accept the same strings.
        #
        # A string is read as a whole and nothing in it is guessed: a date needs a year of four digits and a day, given
        # by its month (`2025-01-15`), by its week (`2025-W03-3`) or by its number in the year (`2025-015`). Besides
        # ISO 8601, a space may stand in place of `T` and before a numeric offset, as in `2025-01-15 10:30:00 +0300`,
        # ` UTC` in place of `Z`, and a time without a date may be written as `10:30 AM`.
        #
        # A string with an offset keeps it. Without one the time is in `Time.zone`. The zone of the server is never
        # used.
        #
        # @api private
        module Iso8601
          EXTENDED_TIME = /(?<hour>\d{2}):(?<minute>\d{2})(?::(?<second>\d{2}(?:[.,]\d+)?))?/
          BASIC_TIME = /(?<hour>\d{2})(?<minute>\d{2})(?<second>\d{2}(?:[.,]\d+)?)?/
          OFFSET = /(?<offset>Z|\ UTC|\ ?[+-]\d{2}(?::?\d{2})?)/i

          # ISO 8601 does not allow a date with hyphens before a time without colons, nor the other way round.
          # A date is a day of a month, of a week or of a year.
          MOMENT = /
            \A(?:
              (?<date>\d{4}-(?:\d{2}-\d{2}|W\d{2}-\d|\d{3})) (?:[T\ ]#{EXTENDED_TIME}#{OFFSET}?)?
              |
              (?<date>\d{4}(?:\d{4}|W\d{3}|\d{3})) (?:[T\ ]#{BASIC_TIME}#{OFFSET}?)?
            )\z
          /xi

          TIME_OF_DAY = /\AT?#{EXTENDED_TIME}#{OFFSET}?\z/i
          TIME_WITH_HALF = /\A(?<hour>0?[1-9]|1[0-2]):(?<minute>\d{2})(?::(?<second>\d{2}))?\ ?(?<half>AM|PM)\z/i

          private_constant :EXTENDED_TIME, :BASIC_TIME, :OFFSET, :MOMENT, :TIME_OF_DAY, :TIME_WITH_HALF

          class << self
            # @param string [String] a date, or a date with a time
            # @return [Date] the date as it is written, whatever the offset is
            # @raise [ArgumentError] if the string is something else or there is no such date or time
            def date(string)
              parts = parts_of(string, :date, MOMENT)

              # The time does not get into the result, but a wrong one makes the whole string wrong.
              day_of(parts).tap { |day| moment(day, parts) }
            end

            # @param string [String] a time, a date with a time, or a date, which gives its midnight
            # @return [Time] a time without a date is today
            # @raise (see .date)
            def time(string)
              parts = parts_of(string, :time, MOMENT, TIME_OF_DAY, TIME_WITH_HALF)

              moment(parts[:date] ? day_of(parts) : today(parts[:offset]), parts)
            end

            # @param string [String] a date with a time, or a date, which gives its midnight
            # @return [DateTime]
            # @raise (see .date)
            def datetime(string)
              parts = parts_of(string, :datetime, MOMENT)

              # ISO 8601 has only the Gregorian calendar. `DateTime` would show days before 1582 in the Julian one.
              moment(day_of(parts), parts).to_datetime.gregorian
            end

            # @return [ActiveSupport::TimeZone] the zone of everything that has no offset of its own
            def zone
              Time.zone
            end

            private

            # The parts by the first pattern that matches, and an `ArgumentError` if none does.
            def parts_of(string, type, *patterns)
              patterns.each do |pattern|
                match = pattern.match(string)
                return match.named_captures(symbolize_names: true) if match
              end

              raise ArgumentError, I18n.t("treaty.attributes.modifiers.cast.invalid_value", value: string, type:)
            end

            # Raises `ArgumentError` if there is no such day, such as February 30.
            def day_of(parts)
              Date.iso8601(parts[:date])
            end

            # Today at this offset, without one today in `Time.zone`.
            def today(offset)
              offset ? Time.now.getlocal(offset_of(offset)).to_date : zone.today
            end

            # A `Time` with the offset from the string or, without one, with that of `Time.zone`.
            def moment(day, parts)
              numbers = [day.year, day.month, day.day, *clock_of(parts)]
              # Adding zero makes the leap second, `23:59:60`, the next minute, as it is in a time without an offset.
              return Time.new(*numbers, offset_of(parts[:offset])) + 0 if parts[:offset]

              time = zone.local(*numbers)
              time.getlocal(time.utc_offset)
            end

            # Hours, minutes and seconds, zero for those that are not written.
            def clock_of(parts)
              [hour_of(parts), parts[:minute].to_i, Rational((parts[:second] || "0").tr(",", "."))]
            end

            # `12 AM` is 0 and `12 PM` is 12.
            def hour_of(parts)
              hour = parts[:hour].to_i
              return hour unless parts[:half]

              (hour % 12) + (parts[:half].casecmp?("PM") ? 12 : 0)
            end

            # `Time.new` accepts neither a space before the offset nor a lowercase `z`.
            def offset_of(text)
              text.strip.upcase
            end
          end
        end
      end
    end
  end
end
