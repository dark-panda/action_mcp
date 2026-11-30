# frozen_string_literal: true

require "test_helper"

class SymbolTypeToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  test "tool is registered and available" do
    assert ActionMCP.tools.key?("symbol_type")
    assert_equal SymbolTypeTool, ActionMCP.tools["symbol_type"]
  end

  test "symbol types are emitted as strings in the input schema" do
    properties = SymbolTypeTool.to_h[:inputSchema][:properties]

    assert_equal "number", properties["number_a"][:type]
    assert_equal "number", properties["number_b"][:type]
    assert_equal "integer", properties["counts"][:items][:type]
  end

  test "symbol types cast attributes like their string equivalents" do
    tool = SymbolTypeTool.new(number_a: "1.5", number_b: "2", counts: [ "3" ])

    assert_equal 1.5, tool.number_a
    assert_equal 2.0, tool.number_b
    assert_equal [ 3 ], tool.counts
  end

  test "validates required properties declared with symbol types" do
    tool = SymbolTypeTool.new

    assert_not tool.valid?
    assert tool.errors[:base].any? { |message| message.include?("number_a") }
  end

  test "rejects non-numeric values for symbol-typed properties" do
    tool = SymbolTypeTool.from_wire("number_a" => "not a number", "number_b" => 2)

    assert_not tool.valid?
    assert tool.errors[:base].any? { |message| message.include?("number_a") }
  end

  test "output schema accepts symbol types" do
    tool_class = Class.new(ApplicationMCPTool) do
      tool_name "symbol_output_schema_tool"
      output_schema do
        property :name, type: :string, required: true
      end
    end

    assert_equal "string", tool_class._output_schema["properties"]["name"]["type"]
  end

  test "array types pass through as lists of strings" do
    tool_class = Class.new(ApplicationMCPTool) do
      tool_name "nullable_type_tool"
      property :name, type: [ "string", :null ]
      collection :tags, type: [ :string, "null" ]
      output_schema do
        property :name, type: [ "string", :null ], required: true
      end
    end

    properties = tool_class.to_h[:inputSchema][:properties]
    assert_equal [ "string", "null" ], properties["name"][:type]
    assert_equal [ "string", "null" ], properties["tags"][:items][:type]
    assert_equal [ "string", "null" ], tool_class._output_schema["properties"]["name"]["type"]

    assert tool_class.from_wire("name" => nil, "tags" => [ "a", nil ]).valid?
    assert_not tool_class.from_wire("name" => 1).valid?
  end

  test "symbols nested in schema options are accepted" do
    tool_class = Class.new(ApplicationMCPTool) do
      tool_name "nested_symbol_type_tool"
      property :filters, type: :object, properties: { level: { type: :string, enum: [ :low, :high ] } }
      collection :ids, type: :integer
      output_schema do
        property :tags, type: :array, items: { type: :string }, required: true
        array :scores, items: { type: :number }
      end
    end

    assert tool_class.from_wire("filters" => { "level" => "low" }, "ids" => [ 1 ]).valid?
    assert_not tool_class.from_wire("filters" => { "level" => "medium" }).valid?
    assert_not tool_class.from_wire("ids" => [ "x" ]).valid?
    schemer = tool_class.output_schemer
    assert_empty ActionMCP::SchemaValidator.validate(schemer, { "tags" => [ "a" ], "scores" => [ 1.5 ] })
    assert_not_empty ActionMCP::SchemaValidator.validate(schemer, { "tags" => [ 1 ] })
  end
end
