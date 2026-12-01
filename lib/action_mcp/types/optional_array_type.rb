# frozen_string_literal: true

module ActionMCP
  module Types
    # Wraps a typed array attribute so an omitted value stays nil instead of
    # being cast to []. Used by `property ..., type: "array"`, where nil means
    # "not provided": it keeps `required: true` meaningful in direct calls and
    # leaves an omitted argument out of schema validation.
    class OptionalArrayType < ActiveModel::Type::Value
      def initialize(array_type)
        @array_type = array_type.is_a?(Symbol) ? ActiveModel::Type.lookup(array_type) : array_type
        super()
      end

      def type
        @array_type.type
      end

      def cast(value)
        value.nil? ? nil : @array_type.cast(value)
      end

      def serialize(value)
        value.nil? ? nil : @array_type.serialize(value)
      end

      def deserialize(value)
        value.nil? ? nil : @array_type.deserialize(value)
      end
    end
  end
end
