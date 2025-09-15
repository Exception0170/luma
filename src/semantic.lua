-- src/semantic.lua
local AST = require("src.ast")

local SemanticAnalyzer = {}
SemanticAnalyzer.__index = SemanticAnalyzer

function SemanticAnalyzer.new()
    local self = setmetatable({}, SemanticAnalyzer)
    self.symbol_table = {
        scopes = {{}}, -- Stack of scopes
        current_scope = 1
    }
    self.functions = {} -- Store function declarations
    self.classes = {}   -- Store class declarations
    self.errors = {}
    return self
end

function SemanticAnalyzer:analyze(ast)
    self.ast = ast
    
    -- First pass: collect all function and class declarations
    self:collect_declarations(ast)
    
    -- Second pass: perform semantic checks
    self:check_statements(ast)
    
    return self.errors
end

function SemanticAnalyzer:collect_declarations(statements)
    for _, stmt in ipairs(statements) do
        if stmt.type == "FunctionDeclaration" then
            self.functions[stmt.name.name] = stmt
        elseif stmt.type == "ClassDeclaration" then
            self.classes[stmt.name.name] = stmt
        end
    end
end

function SemanticAnalyzer:enter_scope()
    table.insert(self.symbol_table.scopes, {})
    self.symbol_table.current_scope = #self.symbol_table.scopes
end

function SemanticAnalyzer:exit_scope()
    table.remove(self.symbol_table.scopes)
    self.symbol_table.current_scope = #self.symbol_table.scopes
end

function SemanticAnalyzer:declare_variable(name, type_annotation, is_const)
    local current_scope = self.symbol_table.scopes[self.symbol_table.current_scope]
    
    if current_scope[name] then
        table.insert(self.errors, "Variable '" .. name .. "' already declared in this scope")
        return false
    end
    
    current_scope[name] = {
        type = type_annotation,
        is_const = is_const,
        is_initialized = false
    }
    return true
end

function SemanticAnalyzer:check_statements(statements)
    for _, stmt in ipairs(statements) do
        self:check_statement(stmt)
    end
end

function SemanticAnalyzer:check_statement(stmt)
    if stmt.type == "VariableDeclaration" then
        self:check_variable_declaration(stmt)
    elseif stmt.type == "FunctionDeclaration" then
        self:check_function_declaration(stmt)
    elseif stmt.type == "ClassDeclaration" then
        self:check_class_declaration(stmt)
    elseif stmt.type == "ExpressionStatement" then
        self:check_expression(stmt.expression)
    elseif stmt.type == "ReturnStatement" then
        self:check_return_statement(stmt)
    elseif stmt.type == "IfStatement" then
        self:check_if_statement(stmt)
    elseif stmt.type == "WhileStatement" then
        self:check_while_statement(stmt)
    elseif stmt.type == "ForStatement" then
        self:check_for_statement(stmt)
    elseif stmt.type == "BreakStatement" then
        self:check_break_statement(stmt)
    elseif stmt.type == "ContinueStatement" then
        self:check_continue_statement(stmt)
    elseif stmt.type == "BlockStatement" then
        self:check_block_statement(stmt)
    end
end



function SemanticAnalyzer:check_function_declaration(stmt)
    -- Enter function scope
    self:enter_scope()
    
    -- Set function context in the new scope
    self.symbol_table.scopes[self.symbol_table.current_scope].__function_context = {
        return_type = stmt.return_type,
        name = stmt.name.name
    }
    
    -- Declare parameters in function scope
    for _, param in ipairs(stmt.parameters) do
        self:declare_variable(param.name, param.type, false)
    end
    
    -- Check function body
    self:check_statements(stmt.body.body)
    
    -- Exit function scope
    self:exit_scope()
end

function SemanticAnalyzer:check_class_declaration(stmt)
    -- For now, just collect class info - detailed checking can come later
    self.classes[stmt.name.name] = stmt
end

function SemanticAnalyzer:check_expression(expr)
    if expr.type == "Identifier" then
        self:check_identifier(expr)
    elseif expr.type == "BinaryExpression" then
        self:check_binary_expression(expr)
    elseif expr.type == "UnaryExpression" then
        self:check_unary_expression(expr)
    elseif expr.type == "CallExpression" then
        self:check_call_expression(expr)
    elseif expr.type == "AssignmentExpression" then
        self:check_assignment_expression(expr)
    elseif expr.type == "MemberExpression" then
        self:check_member_expression(expr)
    elseif expr.type == "NewExpression" then
        self:check_new_expression(expr)
    elseif expr.type == "Literal" then
        self:check_literal(expr)
    elseif expr.type == "ArrayExpression" then
        self:check_array_expression(expr)
    elseif expr.type == "DictExpression" then
        self:check_dict_expression(expr)
    end
end

function SemanticAnalyzer:check_identifier(expr)
    local var_name = expr.name
    local var_info = self:find_variable(var_name)
    
    if not var_info then
        table.insert(self.errors, "Undefined variable '" .. var_name .. "'")
    end
end

function SemanticAnalyzer:find_variable(name)
    -- Search scopes from innermost to outermost
    for i = self.symbol_table.current_scope, 1, -1 do
        local scope = self.symbol_table.scopes[i]
        if scope[name] then
            return scope[name]
        end
    end
    return nil
end



-- Add these missing methods
function SemanticAnalyzer:check_binary_expression(expr)
    self:check_expression(expr.left)
    self:check_expression(expr.right)
end

function SemanticAnalyzer:check_unary_expression(expr)
    self:check_expression(expr.argument)
end


function SemanticAnalyzer:check_member_expression(expr)
    -- First check the object
    self:check_expression(expr.object)
    
    -- For property access (dot notation), we need different handling
    if not expr.computed then
        -- This is a property access: obj.property
        -- We can't validate the property name at compile time for dynamic types like dict
        local object_type = self:get_expression_type(expr.object)
        
        -- If it's a dict, we allow any property access (dynamic nature)
        if object_type and object_type:find("^dict<") then
            -- Dict types allow any property access - this is valid
            return
        end
        
        -- For other types, we might want to validate property existence
        -- (This would require type information about classes/objects)
    else
        -- This is a computed access: array[index] or dict[key]
        self:check_expression(expr.property)
        
        local object_type = self:get_expression_type(expr.object)
        local index_type = self:get_expression_type(expr.property)
        
        -- Validate array index access
        if object_type and object_type:find("%[%]$") then
            -- Arrays should have integer indices
            if index_type ~= "int" and index_type ~= "number" then
                table.insert(self.errors, "Array index must be integer, got " .. index_type)
            end
        end
        
        -- Validate dict key access
        if object_type and object_type:find("^dict<") then
            -- Extract key type from dict<KeyType, ValueType>
            local key_type = object_type:match("^dict<([^,]+),")
            if key_type and index_type ~= key_type and index_type ~= "any" then
                table.insert(self.errors, "Dict key must be of type " .. key_type .. ", got " .. index_type)
            end
        end
    end
end

function SemanticAnalyzer:check_new_expression(expr)
    if expr.callee.type == "Identifier" then
        local class_name = expr.callee.name
        if not self.classes[class_name] then
            table.insert(self.errors, "Undefined class '" .. class_name .. "'")
        end
    end
    
    for _, arg in ipairs(expr.arguments) do
        self:check_expression(arg)
    end
end

function SemanticAnalyzer:check_literal(expr)
    -- Literals are always valid
end

function SemanticAnalyzer:check_array_expression(expr)
    for _, element in ipairs(expr.elements) do
        self:check_expression(element)
    end
end

function SemanticAnalyzer:check_dict_expression(expr)
    for _, property in ipairs(expr.properties) do
        self:check_expression(property.key)
        self:check_expression(property.value)
    end
end


function SemanticAnalyzer:check_if_statement(stmt)
    self:check_expression(stmt.test)
    self:check_statement(stmt.consequent)
    if stmt.alternate then
        self:check_statement(stmt.alternate)
    end
end

function SemanticAnalyzer:check_while_statement(stmt)
    self.loop_depth = self.loop_depth or 0
    self.loop_depth = self.loop_depth + 1
    
    self:check_expression(stmt.test)
    self:check_statement(stmt.body)
    
    self.loop_depth = self.loop_depth - 1
end

function SemanticAnalyzer:check_for_statement(stmt)
    self.loop_depth = self.loop_depth or 0
    self.loop_depth = self.loop_depth + 1
    
    -- Enter for loop scope
    self:enter_scope()
    
    if stmt.init then
        self:check_statement(stmt.init)
    end
    if stmt.test then
        self:check_expression(stmt.test)
    end
    if stmt.update then
        self:check_expression(stmt.update)
    end
    self:check_statement(stmt.body)
    
    -- Exit for loop scope
    self:exit_scope()
    
    self.loop_depth = self.loop_depth - 1
end

function SemanticAnalyzer:check_break_statement(stmt)
    if not self.loop_depth or self.loop_depth == 0 then
        table.insert(self.errors, "Break statement outside of loop")
    end
end

function SemanticAnalyzer:check_continue_statement(stmt)
    if not self.loop_depth or self.loop_depth == 0 then
        table.insert(self.errors, "Continue statement outside of loop")
    end
end

function SemanticAnalyzer:check_block_statement(stmt)
    self:enter_scope()
    self:check_statements(stmt.body)
    self:exit_scope()
end

function SemanticAnalyzer:get_current_function()
    -- Traverse scopes to find the current function context
    for i = self.symbol_table.current_scope, 1, -1 do
        local scope = self.symbol_table.scopes[i]
        if scope.__function_context then
            return scope.__function_context
        end
    end
    return nil
end

-- Add these helper methods to SemanticAnalyzer

-- Replace the get_expression_type method for Literal nodes
function SemanticAnalyzer:get_expression_type(expr)
    if expr.type == "TupleExpression" then
        local element_types = {}
        for _, element in ipairs(expr.elements) do
            table.insert(element_types, self:get_expression_type(element))
        end
        return "tuple<" .. table.concat(element_types, ",") .. ">"
    end
    if expr.type == "Literal" then
        -- Handle numeric literals - detect int vs float
        if expr.literal_type == "number" then
            if math.type(expr.value) == "integer" then
                return "int"
            else
                return "float"
            end
        end
        if expr.literal_type == "boolean" then
            return "bool"
        end
        return expr.literal_type
    elseif expr.type == "Identifier" then
        local var_info = self:find_variable(expr.name)
        return var_info and var_info.type or "any"
    elseif expr.type == "MemberExpression" then
        return self:get_member_expression_type(expr)
    elseif expr.type == "BinaryExpression" then
        return self:get_binary_expression_type(expr)
    elseif expr.type == "UnaryExpression" then
        return self:get_unary_expression_type(expr)
    elseif expr.type == "CallExpression" then
        return self:get_call_expression_type(expr)
    elseif expr.type == "NewExpression" then
        return expr.callee.name  -- Returns the class name
    else
        return "any"  -- Default for unknown expressions
    end
end

function SemanticAnalyzer:check_tuple_assignment(left_identifiers, right_expr, context)
    local right_type = self:get_expression_type(right_expr)
    
    -- Check if right side is a tuple
    if not right_type:match("^%(") then
        table.insert(self.errors, "Cannot unpack non-tuple value of type " .. right_type)
        return
    end
    
    -- Extract tuple element types
    local element_types = {}
    for type_str in right_type:gmatch("[^(),]+") do
        table.insert(element_types, type_str:trim())
    end
    
    -- Check count match
    if #left_identifiers ~= #element_types then
        table.insert(self.errors, "Tuple unpacking mismatch: expected " .. 
            #element_types .. " values, got " .. #left_identifiers .. " variables")
        return
    end
    
    -- Check type compatibility for each assignment
    for i, identifier in ipairs(left_identifiers) do
        local var_info = self:find_variable(identifier.name)
        if var_info then
            self:check_type_compatibility(
                var_info.type,
                element_types[i],
                "tuple unpacking to variable '" .. identifier.name .. "'"
            )
        else
            table.insert(self.errors, "Undefined variable '" .. identifier.name .. "' in tuple unpacking")
        end
    end
end

function SemanticAnalyzer:get_member_expression_type(expr)
    local object_type = self:get_expression_type(expr.object)
    
    if not expr.computed then
        -- Property access: obj.property
        if object_type and object_type:find("^dict<") then
            -- Extract value type from dict<KeyType, ValueType>
            local value_type = object_type:match("^dict<[^,]+,([^>]+)>")
            return value_type or "any"
        end
        -- For other types, we'd need type information about their properties
        return "any"
    else
        -- Computed access: array[index] or dict[key]
        if object_type and object_type:find("%[%]$") then
            -- Array access: return the array element type
            return object_type:gsub("%[%]$", "") or "any"
        elseif object_type and object_type:find("^dict<") then
            -- Dict access: return the value type
            local value_type = object_type:match("^dict<[^,]+,([^>]+)>")
            return value_type or "any"
        end
        return "any"
    end
end

function SemanticAnalyzer:parse_tuple_types(tuple_type)
    local types = {}
    local content = tuple_type:match("^tuple<(.+)>$")
    if content then
        for type_str in content:gmatch("[^,]+") do
            table.insert(types, type_str:match("^%s*(.-)%s*$"))
        end
    end
    return types
end
-- Also update the is_assignable method to handle number -> int/float conversions
function SemanticAnalyzer:is_assignable(target_type, value_type)
    if target_type:match("^tuple<") and value_type:match("^tuple<") then
        -- Extract tuple types: tuple<int,string> -> {"int", "string"}
        local target_types = self:parse_tuple_types(target_type)
        local value_types = self:parse_tuple_types(value_type)
        
        if #target_types ~= #value_types then
            return false
        end
        
        for i = 1, #target_types do
            if not self:is_assignable(target_types[i], value_types[i]) then
                return false
            end
        end
        return true
    end
    -- Any can be assigned to anything
    if value_type == "any" or target_type == "any" then
        return true
    end
    
    -- Same types are always assignable
    if target_type == value_type then
        return true
    end

    if (target_type == "bool" and value_type == "boolean") or
       (target_type == "boolean" and value_type == "bool") then
        return true
    end
    
    -- Numeric type conversions
    if (target_type == "float" and (value_type == "int" or value_type == "number")) or
       (target_type == "int" and value_type == "number") then
        return true
    end
    
    -- String/char conversions  
    if (target_type == "string" and value_type == "char") then
        return true
    end
    
    -- Array type checking (basic)
    if target_type:find("%[%]$") and value_type:find("%[%]$") then
        return true  -- TODO: Better array type checking
    end
    
    return false
end

function SemanticAnalyzer:get_binary_expression_type(expr)
    local left_type = self:get_expression_type(expr.left)
    local right_type = self:get_expression_type(expr.right)
    
    -- For arithmetic operations, result type depends on operand types
    if expr.operator == "+" or expr.operator == "-" or expr.operator == "*" or expr.operator == "/" then
        if left_type == "float" or right_type == "float" then
            return "float"
        else
            return "int"
        end
    end
    
    -- For comparisons, result is always bool
    if expr.operator == "==" or expr.operator == "!=" or expr.operator == "<" or 
       expr.operator == "<=" or expr.operator == ">" or expr.operator == ">=" then
        return "bool"
    end
    
    -- For logical operations, result is bool
    if expr.operator == "&&" or expr.operator == "||" then
        return "bool"
    end
    
    return "any"
end

function SemanticAnalyzer:get_unary_expression_type(expr)
    local arg_type = self:get_expression_type(expr.argument)
    
    if expr.operator == "!" then
        return "bool"
    elseif expr.operator == "-" then
        return arg_type  -- Same type as operand
    else
        return "any"
    end
end

function SemanticAnalyzer:get_call_expression_type(expr)
    if expr.callee.type == "Identifier" then
        local func = self.functions[expr.callee.name]
        return func and func.return_type or "any"
    end
    return "any"
end

function SemanticAnalyzer:check_type_compatibility(expected_type, actual_type, context)
    if not self:is_assignable(expected_type, actual_type) then
        table.insert(self.errors, "Type mismatch: expected " .. expected_type .. 
                        ", got " .. actual_type .. " in " .. context)
        return false
    end
    return true
end

-- Update the variable declaration checking
function SemanticAnalyzer:check_variable_declaration(stmt)
    for _, decl in ipairs(stmt.declarations) do
        local var_name = decl.identifier.name
        local var_type = decl.type_annotation
        
        -- Declare variable in current scope
        if not self:declare_variable(var_name, var_type, stmt.is_const) then
            return
        end
        
        -- Check initializer expression if present
        if decl.initializer then
            self:check_expression(decl.initializer)
            local initializer_type = self:get_expression_type(decl.initializer)
            
            -- Check type compatibility
            self:check_type_compatibility(
                var_type, 
                initializer_type,
                "variable '" .. var_name .. "' initialization"
            )
        end
    end
end

-- Update assignment checking
function SemanticAnalyzer:check_assignment_expression(expr)
    if expr.left and expr.left.type == "Identifier" and expr.right and expr.right.type == "CallExpression" then
        -- This might be a tuple assignment, we'll handle it in code generation
        -- For now, just check the expressions are valid
        self:check_expression(expr.left)
        self:check_expression(expr.right)
        return
    end

    self:check_expression(expr.left)
    self:check_expression(expr.right)
    
    -- Check if left side is assignable
    if expr.left.type == "Identifier" then
        local var_info = self:find_variable(expr.left.name)
        if var_info then
            if var_info.is_const then
                table.insert(self.errors, "Cannot assign to constant variable '" .. expr.left.name .. "'")
            end
            
            -- Check type compatibility
            local left_type = var_info.type
            local right_type = self:get_expression_type(expr.right)
            
            self:check_type_compatibility(
                left_type,
                right_type,
                "assignment to variable '" .. expr.left.name .. "'"
            )
        end
    elseif expr.left.type == "MemberExpression" then
        -- Handle member assignment: obj.property = value or array[index] = value
        local left_type = self:get_expression_type(expr.left)
        local right_type = self:get_expression_type(expr.right)
        
        self:check_type_compatibility(
            left_type,
            right_type,
            "member assignment"
        )
    end
end

-- Update function call checking with type validation
function SemanticAnalyzer:check_call_expression(expr)
    -- Check if it's a function call
    if expr.callee.type == "Identifier" then
        local func_name = expr.callee.name
        
        -- Check if function exists
        if not self.functions[func_name] then
            table.insert(self.errors, "Undefined function '" .. func_name .. "'")
            return
        end
        
        local func_decl = self.functions[func_name]
        
        -- Check argument count matches parameter count
        if #expr.arguments ~= #func_decl.parameters then
            table.insert(self.errors, "Function '" .. func_name .. "' expects " .. 
                #func_decl.parameters .. " arguments, but got " .. #expr.arguments)
        end
        
        -- Check each argument type
        for i, arg in ipairs(expr.arguments) do
            self:check_expression(arg)
            
            if i <= #func_decl.parameters then
                local param = func_decl.parameters[i]
                local arg_type = self:get_expression_type(arg)
                
                self:check_type_compatibility(
                    param.type,
                    arg_type,
                    "argument " .. i .. " of function '" .. func_name .. "'"
                )
            end
        end
    else
        -- Method call or other callable expression
        self:check_expression(expr.callee)
        for _, arg in ipairs(expr.arguments) do
            self:check_expression(arg)
        end
    end
end

-- Update return statement checking with type validation
function SemanticAnalyzer:check_return_statement(stmt)
    local current_function = self:get_current_function()
    
    if current_function then
        if stmt.argument then
            self:check_expression(stmt.argument)
            local return_type = self:get_expression_type(stmt.argument)
            
            if current_function.return_type == "void" then
                table.insert(self.errors, "Cannot return value from void function")
            else
                self:check_type_compatibility(
                    current_function.return_type,
                    return_type,
                    "return statement"
                )
            end
        elseif current_function.return_type ~= "void" then
            table.insert(self.errors, "Function must return a value of type " .. current_function.return_type)
        end
    else
        table.insert(self.errors, "Return statement outside of function")
    end
end

return SemanticAnalyzer