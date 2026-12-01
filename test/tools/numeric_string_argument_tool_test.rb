# frozen_string_literal: true

require "test_helper"

class NumericStringArgumentToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  def tool_class
    @tool_class ||= Class.new(ApplicationMCPTool) do
      tool_name "numeric_string_argument_tool"
      property :limit, type: :integer
      property :ratio, type: :number
      property :count, type: [ :integer, :null ]
      property :code, type: [ :string, :integer ]
      property :ids, type: :array, items: { type: :integer }
      property :offset, type: :integer, default: 0
      alias_property :skip, :offset

      def perform
        render(text: "ok")
      end
    end
  end

  test "a numeric string passes for an integer property and is converted" do
    tool = tool_class.from_wire("limit" => "10")

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal 10, tool.limit
    assert_equal({ "limit" => 10 }, tool.instance_variable_get(:@_wire_arguments))
    assert_not tool_class.call("limit" => "10").error?
  end

  test "a numeric string passes for a number property and is converted" do
    tool = tool_class.from_wire("ratio" => "3.5")

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal 3.5, tool.ratio
  end

  test "an integer string passes for a number property" do
    assert tool_class.from_wire("ratio" => "10").valid?
  end

  test "non-numeric strings are still rejected" do
    assert_not tool_class.from_wire("limit" => "abc").valid?
    assert_not tool_class.from_wire("ratio" => "abc").valid?
  end

  test "a decimal or non-decimal string is still rejected for an integer property" do
    assert_not tool_class.from_wire("limit" => "3.5").valid?
    assert_not tool_class.from_wire("limit" => "0x1A").valid?
  end

  test "a type list that includes integer converts numeric strings" do
    tool = tool_class.from_wire("count" => "4")

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal({ "count" => 4 }, tool.instance_variable_get(:@_wire_arguments))
  end

  test "a type list that includes string keeps the string" do
    tool = tool_class.from_wire("code" => "10")

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal({ "code" => "10" }, tool.instance_variable_get(:@_wire_arguments))
  end

  test "aliases and symbol keys are converted" do
    assert_equal({ skip: 5 }, tool_class.send(:normalize_wire_arguments, { skip: "5" }))
    assert tool_class.from_wire(skip: "5").valid?
  end

  test "nested numeric strings are left alone" do
    assert_not tool_class.from_wire("ids" => [ "1" ]).valid?
  end

  test "null and array behaviour is unchanged" do
    tool = tool_class.from_wire("limit" => nil, "offset" => nil)

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_nil tool.limit
    assert_equal 0, tool.offset
    assert_nil tool.ids
  end
end
