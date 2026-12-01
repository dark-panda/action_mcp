# frozen_string_literal: true

require "json_schemer"

module ActionMCP
  module SchemaValidator
    DEFAULT_DIALECT = "https://json-schema.org/draft/2020-12/schema"

    module_function

    # format: false compiles `format` as an annotation only, as draft 2020-12
    # does by default, instead of asserting it.
    def compile(schema, context: "JSON Schema", format: true)
      normalized_schema = normalize_schema(schema)
      schema_errors = JSONSchemer.validate_schema(normalized_schema).to_a

      if schema_errors.any?
        raise ArgumentError, "Invalid #{context}: #{error_messages(schema_errors).join(', ')}"
      end

      JSONSchemer.schema(normalized_schema, format: format)
    rescue JSONSchemer::UnknownRef => e
      raise ArgumentError, "Invalid #{context}: unknown schema dialect or reference #{e.message.inspect}"
    end

    def validate(schemer, value)
      schemer.validate(normalize(value)).to_a
    end

    def error_messages(errors)
      errors.filter_map { |error| error["error"] }.uniq
    end

    # Schemas are compiled as they appear on the wire, where JSON has no
    # Symbols: keys and Symbol values at any depth become Strings, so
    # `items: { type: :string }` or `enum: [:low, :high]` work as written.
    def normalize_schema(value)
      case value
      when Hash
        value.each_with_object({}) { |(key, item), result| result[key.to_s] = normalize_schema(item) }
      when Array
        value.map { |item| normalize_schema(item) }
      when Symbol
        value.to_s
      else
        value
      end
    end

    # Values are validated in the JSON form the client receives: a Date is
    # validated as "2026-12-01", a Symbol as a String, any object through its
    # as_json. Only the copy being validated changes, never the caller's value.
    # Floats pass through as_json unchanged, so no precision is lost.
    def normalize(value)
      value.as_json
    end
  end
end
