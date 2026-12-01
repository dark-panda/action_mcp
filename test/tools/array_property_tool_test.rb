# frozen_string_literal: true

require "test_helper"

class ArrayPropertyToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  def array_tool(**items)
    Class.new(ApplicationMCPTool) do
      tool_name "array_property_tool"
      property :ids, type: :array, **items

      def perform
        render(text: ids.inspect)
      end
    end
  end

  test "an array of strings is accepted on a direct call and kept as an array" do
    tool = array_tool(items: { type: :string }).new(ids: [ "a", "b" ])

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal [ "a", "b" ], tool.ids
    assert_not tool.call.is_error
  end

  test "items given with String keys and values are honoured" do
    tool = array_tool(items: { "type" => "string" }).new(ids: [ "a" ])

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal [ "a" ], tool.ids
  end

  test "integer items cast like a collection of integers" do
    tool = array_tool(items: { type: :integer }).new(ids: [ "1", 2 ])

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal [ 1, 2 ], tool.ids
  end

  test "number items cast like a collection of numbers" do
    tool = array_tool(items: { type: "number" }).new(ids: [ "1.5", 2 ])

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal [ 1.5, 2.0 ], tool.ids
  end

  test "an array of objects passes through uncast" do
    entries = [ { "id" => "a", "rank" => 1 } ]
    tool = array_tool(items: { type: :object }).new(ids: entries)

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal entries, tool.ids
  end

  test "an array without items passes through uncast" do
    tool = array_tool.new(ids: [ "a", 1 ])

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal [ "a", 1 ], tool.ids
  end

  test "an omitted array property stays nil for every items type" do
    [ { type: :string }, { type: :integer }, { type: :number }, { type: :object }, nil ].each do |items|
      tool = (items ? array_tool(items: items) : array_tool).new

      assert tool.valid?, "#{items.inspect}: #{tool.errors.full_messages.inspect}"
      assert_nil tool.ids, "items #{items.inspect}"
    end
  end

  test "an explicitly empty array is kept as an empty array" do
    tool = array_tool(items: { type: :string }).new(ids: [])

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal [], tool.ids
  end

  test "a required array property must be provided in a direct call" do
    tool_class = Class.new(ApplicationMCPTool) do
      tool_name "required_array_property_tool"
      property :ids, type: :array, items: { type: :string }, required: true
    end

    missing = tool_class.new
    assert_not missing.valid?
    assert missing.errors[:base].any? { |message| message.include?("ids") }, missing.errors.full_messages.inspect

    assert tool_class.new(ids: [ "a" ]).valid?
  end

  test "collections still default to an empty array" do
    tool_class = Class.new(ApplicationMCPTool) do
      tool_name "collection_default_tool"
      collection :tags, type: :string
    end

    assert_equal [], tool_class.new.tags
  end

  test "the emitted JSON Schema is unchanged" do
    property = array_tool(items: { type: :string }).to_h[:inputSchema][:properties]["ids"]

    assert_equal({ type: "array", items: { type: :string } }, property)
  end

  test "wire validation still rejects values that do not match the schema" do
    tool_class = array_tool(items: { type: :string })

    assert tool_class.from_wire("ids" => [ "a" ]).valid?
    assert_not tool_class.from_wire("ids" => "a").valid?
    assert_not tool_class.from_wire("ids" => [ 1 ]).valid?
  end
end
