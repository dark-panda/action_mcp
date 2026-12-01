# frozen_string_literal: true

require "test_helper"

class NullArgumentToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  def tool_class
    @tool_class ||= Class.new(ApplicationMCPTool) do
      tool_name "null_argument_tool"
      property :name, type: :string, required: true
      property :renewal_date, type: :string, format: "date"
      property :status, type: :string, default: "active"
      property :note, type: [ :string, :null ]
      property :project_ids, type: :array, items: { type: :string }
      property :thread_id, type: :string
      alias_property :root_id, :thread_id

      def perform
        render(text: attributes.compact.inspect)
      end
    end
  end

  test "an optional property sent as null passes validation and reads as nil" do
    tool = tool_class.from_wire("name" => "a", "renewal_date" => nil)

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_nil tool.renewal_date
    assert_not tool_class.call("name" => "a", "renewal_date" => nil).is_error
  end

  test "an optional property sent as null gets its default, as if omitted" do
    tool = tool_class.from_wire("name" => "a", "status" => nil)

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_equal "active", tool.status
  end

  test "a property whose type includes null keeps the null" do
    arguments = { "name" => "a", "note" => nil }
    tool = tool_class.from_wire(arguments)

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_nil tool.note
    assert_equal arguments, tool.instance_variable_get(:@_wire_arguments)
  end

  test "a required property sent as null fails as missing" do
    tool = tool_class.from_wire("name" => nil)

    assert_not tool.valid?
    assert tool.errors[:base].any? { |message| message.include?("missing required properties: name") },
           tool.errors.full_messages.inspect
  end

  test "an array property sent as null or omitted stays nil" do
    [ { "name" => "a", "project_ids" => nil }, { "name" => "a" } ].each do |arguments|
      tool = tool_class.from_wire(arguments)

      assert tool.valid?, tool.errors.full_messages.inspect
      assert_nil tool.project_ids
    end
  end

  test "an alias sent as null is treated as omitted" do
    tool = tool_class.from_wire("name" => "a", "root_id" => nil)

    assert tool.valid?, tool.errors.full_messages.inspect
    assert_nil tool.thread_id
  end

  test "symbol keys are handled like string keys" do
    tool = tool_class.from_wire(name: "a", renewal_date: nil)

    assert tool.valid?, tool.errors.full_messages.inspect
  end

  test "non-null values are still validated" do
    assert_not tool_class.from_wire("name" => "a", "renewal_date" => 5).valid?
  end

  test "nested nulls are left alone" do
    nested_class = Class.new(ApplicationMCPTool) do
      tool_name "nested_null_argument_tool"
      property :filters, type: :object, properties: { owner: { type: :string } }
    end

    assert_not nested_class.from_wire("filters" => { "owner" => nil }).valid?
  end
end
