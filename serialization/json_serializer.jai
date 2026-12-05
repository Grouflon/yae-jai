JsonSerializer :: struct
{
    #as using serializer: Serializer;

    Context :: struct
    {
        value: *JSON_Value;
        current_index: int = -1;
    }

    root_value: JSON_Value;
    context_stack: [..]Context;
    context_stack.allocator = temporary_allocator;

    begin = (serializer: *Serializer) { json_serializer_begin(cast(*JsonSerializer)serializer); };
    end =   (serializer: *Serializer) { json_serializer_end(cast(*JsonSerializer)serializer); };

    begin_array =     (serializer: *Serializer, size: *s64, key: string) -> bool { return json_serializer_begin_array(cast(*JsonSerializer)serializer, size, key); };
    set_array_index = (serializer: *Serializer, index: s64) -> bool              { return json_serializer_set_array_index(cast(*JsonSerializer)serializer, index); };
    next_array_item = (serializer: *Serializer) -> bool                          { return json_serializer_next_array_item(cast(*JsonSerializer)serializer); };
    end_array =       (serializer: *Serializer) -> bool                          { return json_serializer_end_array(cast(*JsonSerializer)serializer); };

    begin_object = (serializer: *Serializer, keys: *[]string, key: string) -> bool { return json_serializer_begin_object(cast(*JsonSerializer)serializer, keys, key); };
    end_object   = (serializer: *Serializer) -> bool                               { return json_serializer_end_object(cast(*JsonSerializer)serializer); };

    _serialize_null =    (serializer: *Serializer, key: string) -> bool                  { return serialize_null(cast(*JsonSerializer)serializer, key); };
    serialize_bool =    (serializer: *Serializer, value: *bool, key: string) -> bool    { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_u8 =      (serializer: *Serializer, value: *u8, key: string) -> bool      { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_u16 =     (serializer: *Serializer, value: *u16, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_u32 =     (serializer: *Serializer, value: *u32, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_u64 =     (serializer: *Serializer, value: *u64, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_s8 =      (serializer: *Serializer, value: *s8, key: string) -> bool      { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_s16 =     (serializer: *Serializer, value: *s16, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_s32 =     (serializer: *Serializer, value: *s32, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_s64 =     (serializer: *Serializer, value: *s64, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_s64 =     (serializer: *Serializer, value: *s64, key: string) -> bool     { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_float32 = (serializer: *Serializer, value: *float32, key: string) -> bool { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_float64 = (serializer: *Serializer, value: *float64, key: string) -> bool { return serialize(cast(*JsonSerializer)serializer, value, key); };
    serialize_string =  (serializer: *Serializer, value: *string, key: string, allocator: *Allocator) -> bool  { return serialize(cast(*JsonSerializer)serializer, value, key, allocator); };
}

json_serializer_open_json_file :: (serializer: *JsonSerializer, path :string) -> bool
{
    assert(serializer != null);
    assert(serializer.mode == .NONE);

    push_allocator(temporary_allocator);
    content, success: = read_entire_file(path);
    if !success { return false; }

    return json_serializer_set_json_string(serializer, content);
}

json_serializer_set_json_string :: (serializer: *JsonSerializer, json_string :string) -> bool
{
    assert(serializer != null);
    assert(serializer.mode == .NONE);

    push_allocator(temporary_allocator);
    success, value: = json_parse_string(json_string);
    if !success { return false; }

    json_serializer_set_json_data(serializer, value);
    return true;
}

json_serializer_set_json_data :: (serializer: *JsonSerializer, root :JSON_Value)
{
    assert(serializer != null);
    assert(serializer.mode == .NONE);
    serializer.root_value = root;
}

json_serializer_write_json_file :: (serializer: *JsonSerializer, path :string) -> bool
{
    json_string: = json_serializer_get_json_string(serializer);
    write_entire_file(path, json_string);
    return true;
}

json_serializer_get_json_string :: (serializer: *JsonSerializer, minify:bool = false, allocator: Allocator = temporary_allocator) -> string
{
    assert(serializer != null);
    assert(serializer.mode == .NONE);

    push_allocator(allocator);
    builder: String_Builder;
    json_write_json_value(*builder, serializer.root_value, indent_char = ifx minify then "" else "\t");
    json_string: = builder_to_string(*builder);

    return json_string;
}

json_serializer_get_json_data :: (serializer: *JsonSerializer) -> JSON_Value
{
    assert(serializer != null);
    return serializer.root_value;
}

#scope_file

json_serializer_begin :: (using s: *JsonSerializer)
{
    if mode == .WRITE
    {
        root_value = .{};
    }
}

json_serializer_end :: (using s: *JsonSerializer)
{
    assert(context_stack.count == 0);
}

serialize :: (using s: *JsonSerializer, value: *bool, key: string = "") -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    success, current_value: = get_current_value(s, key);
    if !success { return false; }

    if mode == {
        case .READ;
        {
            if current_value.type != .BOOLEAN
            {
                last_error = "Read value is not of type bool";
                return false;
            }

            value.* = current_value.boolean;
        }
        case .WRITE;
        {
            current_value.type = .BOOLEAN;
            current_value.boolean = value.*;
        }
    }
    return true;
}

serialize_number :: inline (using s: *JsonSerializer, value: *$T, key: string = "") -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    success, current_value: = get_current_value(s, key);
    if !success { return false; }

    if mode == {
        case .READ;
        {
            if current_value.type != .NUMBER
            {
                last_error = "Read value is not of type number";
                return false;
            }

            value.* = cast(T) current_value.number;
        }
        case .WRITE;
        {
            current_value.type = .NUMBER;
            current_value.number = cast(float64) value.*;
        }
    }
    return true;
}

serialize_null :: (using s: *JsonSerializer, key: string = "") -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    success, current_value: = get_current_value(s, key);
    if !success { return false; }

    if mode == {
        case .READ;
        {
            if current_value.type != .NULL
            {
                last_error = "Read value is not of type null";
                return false;
            }
        }
        case .WRITE;
        {
            current_value.type = .NULL;
        }
    }
    return true;
}

serialize :: (serializer: *JsonSerializer, value: *u8, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *u16, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *u32, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *u64, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *s8, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *s16, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *s32, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *s64, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *float32, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (serializer: *JsonSerializer, value: *float64, key: string = "") -> bool
{
    return serialize_number(serializer, value, key);
}

serialize :: (using s: *JsonSerializer, value: *string, key: string = "", allocator: *Allocator) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    success, current_value: = get_current_value(s, key);
    if !success { return false; }

    if mode == {
        case .READ;
        {
            if current_value.type != .STRING
            {
                last_error = "Read value is not of type string";
                return false;
            }

            push_allocator(ifx allocator != null then allocator else *context.default_allocator);
            free(value.*);
            value.* = copy_string(current_value.str);
        }
        case .WRITE;
        {
            current_value.type = .STRING;
            current_value.str = copy_temporary_string(value.*);
        }
    }
    return true;
}

json_serializer_begin_array :: (using s: *JsonSerializer, size: *s64, key: string) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    success, current_value: = get_current_value(s, key);
    if !success { return false; }

    if mode ==
    {
        case .READ;
        {
            if (current_value.type != .ARRAY)
            {
                last_error = "Read value is not of type array";
                return false;
            }
            size.* = current_value.array.count;
        }
        case .WRITE;
        {
            byte_size: = size.* * size_of(JSON_Value);
            current_value.type = .ARRAY;
            current_value.array.data = talloc(byte_size);
            memset(current_value.array.data, 0, byte_size);
            current_value.array.count = size.*;
        }
    }
    array_add(*context_stack, .{ value = current_value });

    return true;
}

json_serializer_set_array_index :: (using s: *JsonSerializer, index: s64) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    if context_stack.count == 0 || array_back(context_stack).value.type != .ARRAY
    {
        last_error = "Setting index outside of an array";
        return false;
    }

    current_context: = array_back(context_stack);
    array_count: = current_context.value.array.count;
    if index < 0 || index >= array_count
    {
        last_error = tprint("index % is outside of array range (count=%)", index, array_count);
        return false;
    }

    current_context.current_index = index;
    return true;
}

json_serializer_next_array_item :: (using s: *JsonSerializer) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    current_context: = array_back(context_stack);
    return json_serializer_set_array_index(s, current_context.current_index + 1);
}

json_serializer_end_array :: (using s: *JsonSerializer) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    if context_stack.count == 0 || array_back(context_stack).value.type != .ARRAY
    {
        last_error = "Ending an array that was never began";
        return false;
    }
    pop(*context_stack);

    return true;
}

json_serializer_begin_object :: (using s: *JsonSerializer, keys: *[]string, key: string) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    success, current_value: = get_current_value(s, key);
    if !success { return false; }

    if mode ==
    {
        case .READ;
        {
            if (current_value.type != .OBJECT)
            {
                last_error = "Read value is not of type object";
                return false;
            }

            assert(current_value.object != null);
            if keys != null
            {
                keys.count = current_value.object.count;
                keys.data = talloc(current_value.object.count * size_of(string));
                i: int = 0;
                for value, key: current_value.object
                {
                    (keys.*)[i] = key;
                    i += 1;
                }
            }
        }
        case .WRITE;
        {
            if current_value.type == .NULL
            {
                current_value.type = .OBJECT;
                current_value.object = talloc(size_of(JSON_Object));
                Initialize(current_value.object);
                current_value.object.allocator = temporary_allocator;
            }
            else if current_value.type != .OBJECT
            {
                assert(false, "We are overwriting above another type.");
            }
        }
    }
    array_add(*context_stack, .{ value = current_value });

    return true;
}

json_serializer_end_object :: (using s: *JsonSerializer) -> bool
{
    assert(s != null);
    assert(mode != .NONE);

    if context_stack.count == 0 || array_back(context_stack).value.type != .OBJECT
    {
        last_error = "Ending an object that was never began";
        return false;
    }
    pop(*context_stack);

    return true;
}

get_current_value :: (using s: *JsonSerializer, key: string) -> bool, *JSON_Value
{
    assert(s != null);
    assert(mode != .NONE);

    top_context: = array_back(context_stack);

    if key.count != 0 && (top_context == null || top_context.value.type != .OBJECT)
    {
        last_error = "Cannot serialize item with id outside of any object scope.";
        return false, null;
    }

    // First value
    if top_context == null
    {
        return true, *root_value;
    }

    // Nested values
    if top_context.value.type == {
        case .ARRAY;
        {
            if top_context.current_index < 0 || top_context.current_index >= top_context.value.array.count
            {
                last_error = tprint("Cannot serialize item out of the range of the array (index=%, size=%). Did you forget to call `serializer_set_array_index`?", top_context.current_index, top_context.value.array.count);
                return false, null;
            }

            return true, top_context.value.array.data + top_context.current_index;
        }

        case .OBJECT;
        {
            assert(top_context.value.object != null);
            
            if key.count == 0
            {
                last_error = "Cannot serialize into an object without a key";
                return false, null;
            }

            if mode == {
                case .WRITE;
                {
                    new_value: *JSON_Value = table_add(top_context.value.object, key, .{});
                    return true, new_value;
                }
                case .READ;
                {
                    value: = table_find_pointer(top_context.value.object, key);
                    if value == null
                    {
                        last_error = tprint("Failed to read key \"%\".", key);
                        return false, null;
                    }
                    return true, value;
                }
            }
        }

        case;
        {
            if mode == {
                case .WRITE;
                {
                    last_error = "Cannot serialize nested item outside of an array, an object, or the root of the json document.";
                    return false, null;
                }

                case .READ;
                {
                    return true, top_context.value;
                }
            }
            
        }
    }
    return false, null;
}
