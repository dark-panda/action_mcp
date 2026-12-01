# frozen_string_literal: true

require "test_helper"

class SchemaValidatorTest < ActiveSupport::TestCase
  def string_schema(format: nil)
    property = { "type" => "string" }
    property["format"] = format if format
    ActionMCP::SchemaValidator.compile({ "type" => "object", "properties" => { "v" => property } })
  end

  test "a Date validates as the date string it serializes to" do
    errors = ActionMCP::SchemaValidator.validate(string_schema(format: "date"), { "v" => Date.new(2026, 12, 1) })

    assert_empty errors
  end

  test "a Time validates as the date-time string it serializes to" do
    errors = ActionMCP::SchemaValidator.validate(string_schema(format: "date-time"), { v: Time.utc(2026, 12, 1, 9, 30) })

    assert_empty errors
  end

  test "a Symbol validates as a string" do
    errors = ActionMCP::SchemaValidator.validate(string_schema, { v: :high })

    assert_empty errors
  end

  test "values nested in arrays and hashes are validated in JSON form" do
    schemer = ActionMCP::SchemaValidator.compile({
      "type" => "array",
      "items" => { "type" => "object", "properties" => { "due" => { "type" => "string", "format" => "date" } } }
    })

    assert_empty ActionMCP::SchemaValidator.validate(schemer, [ { due: Date.new(2026, 12, 1) } ])
  end

  test "floats keep their full precision" do
    schemer = ActionMCP::SchemaValidator.compile({ "type" => "number", "const" => 28.571428571428573 })

    assert_empty ActionMCP::SchemaValidator.validate(schemer, 28.571428571428573)
  end

  test "non-JSON values are still rejected" do
    errors = ActionMCP::SchemaValidator.validate(string_schema, { "v" => 42 })

    assert_not_empty errors
  end

  test "normalize does not modify the value it is given" do
    value = { v: Date.new(2026, 12, 1) }
    ActionMCP::SchemaValidator.normalize(value)

    assert_equal({ v: Date.new(2026, 12, 1) }, value)
  end
end
