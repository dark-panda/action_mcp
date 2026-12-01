# frozen_string_literal: true

require "test_helper"

class InputFormatToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  def tool_class
    @tool_class ||= Class.new(ApplicationMCPTool) do
      tool_name "input_format_tool"
      property :due_on, type: :string, format: "date"
      property :due_at, type: :string, format: "date-time"
      property :limit, type: :integer

      def perform
        render(text: "ok")
      end
    end
  end

  test "an empty string passes a date format input" do
    tool = tool_class.from_wire("due_on" => "")

    assert tool.valid?, tool.errors.full_messages.inspect
  end

  test "a plain date passes a date-time format input" do
    tool = tool_class.from_wire("due_at" => "2026-11-01")

    assert tool.valid?, tool.errors.full_messages.inspect
  end

  test "an empty string passes a date-time format input" do
    assert tool_class.from_wire("due_at" => "").valid?
  end

  test "input types are still asserted" do
    assert_not tool_class.from_wire("due_on" => 20261101).valid?
  end

  test "output validation still asserts formats" do
    output_class = Class.new(ApplicationMCPTool) do
      tool_name "output_format_tool"
      output_schema do
        property :due_on, type: "string", format: "date", required: true
      end

      def perform
        render(structured: { due_on: "not a date" })
      end
    end

    result = output_class.new.call

    assert result.error?, "a bad output format should be rejected"
    assert_includes result.to_h.dig(:content, -1, :text), "does not match output_schema"
  end

  test "SchemaValidator.compile asserts formats unless format: false" do
    schema = { "type" => "string", "format" => "date" }

    assert_not_empty ActionMCP::SchemaValidator.validate(ActionMCP::SchemaValidator.compile(schema), "")
    assert_empty ActionMCP::SchemaValidator.validate(ActionMCP::SchemaValidator.compile(schema, format: false), "")
  end
end
