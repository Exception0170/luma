-- src/ast_viewer.lua
local ASTViewer = {}
ASTViewer.__index = ASTViewer

function ASTViewer.new()
    local self = setmetatable({}, ASTViewer)
    return self
end

function ASTViewer:display(ast, title)
    title = title or "AST Structure"
    print("\n" .. string.rep("=", 70))
    print(" " .. title)
    print(string.rep("=", 70))
    
    for i, node in ipairs(ast) do
        print(string.format("\nStatement %d:", i))
        self:displayNode(node, 1)
    end
    
    print(string.rep("=", 70))
end

function ASTViewer:displayNode(node, depth)
    local indent = string.rep("  ", depth)
    
    if not node or type(node) ~= "table" then
        print(indent .. "NULL or non-table node")
        return
    end
    
    -- Display basic node info
    local nodeInfo = string.format("%s%s (line %d)", indent, node.type, node.line or 0)
    print(nodeInfo)
    
    -- Special handling for empty or problematic nodes
    if self:isEmptyNode(node) then
        print(indent .. "  ⚠️  EMPTY OR MALFORMED NODE")
        self:displayNodeContents(node, depth + 1)
        return
    end
    
    -- Display node-specific details
    if node.type == "ClassDeclaration" then
        self:displayClassDeclaration(node, depth + 1)
    elseif node.type == "PropertyDeclaration" then
        self:displayPropertyDeclaration(node, depth + 1)
    elseif node.type == "MethodDeclaration" then
        self:displayMethodDeclaration(node, depth + 1)
    elseif node.type == "ThisExpression" then
        self:displayThisExpression(node, depth + 1)
    elseif node.type == "SuperExpression" then
        self:displaySuperExpression(node, depth + 1)
    elseif node.type == "NewExpression" then
        self:displayNewExpression(node, depth + 1)
    elseif node.type == "TupleExpression" then
        self:displayTupleExpression(node, depth + 1)
    elseif node.type == "MemberExpression" then
        self:displayMemberExpression(node, depth + 1)
    elseif node.type == "ReturnStatement" then
        self:displayReturnStatement(node, depth + 1)
    elseif node.type == "FunctionDeclaration" then
        self:displayFunction(node, depth + 1)
    elseif node.type == "UpdateExpression" then
        self:displayUpdateExpression(node, depth + 1)
    elseif node.type == "ForStatement" then
        self:displayForStatement(node, depth + 1)
    elseif node.type == "VariableDeclaration" then
        self:displayVariableDeclaration(node, depth + 1)
    elseif node.type == "AssignmentExpression" then
        self:displayAssignmentExpression(node, depth + 1)
    elseif node.type == "ExpressionStatement" then
        self:displayExpressionStatement(node, depth + 1)
    elseif node.type == "BlockStatement" then
        self:displayBlockStatement(node, depth + 1)
    elseif node.type == "IfStatement" then
        self:displayIfStatement(node, depth + 1)
    elseif node.type == "WhileStatement" then
        self:displayWhileStatement(node, depth + 1)
    elseif node.type == "CallExpression" then
        self:displayCallExpression(node, depth + 1)
    elseif node.type == "BinaryExpression" then
        self:displayBinaryExpression(node, depth + 1)
    elseif node.type == "UnaryExpression" then
        self:displayUnaryExpression(node, depth + 1)
    elseif node.type == "Identifier" then
        self:displayIdentifier(node, depth + 1)
    elseif node.type == "Literal" then
        self:displayLiteral(node, depth + 1)
    elseif node.type == "ArrayExpression" then
        self:displayArrayExpression(node, depth + 1)
    elseif node.type == "DictExpression" then
        self:displayDictExpression(node, depth + 1)
    else
        self:displayGenericNode(node, depth + 1)
    end
end

function ASTViewer:displayMemberExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    local access_type = node.computed and "Computed (array access)" or "Property (dot access)"
    print(indent .. "Type: " .. access_type)
    
    print(indent .. "Object:")
    if node.object then
        self:displayNode(node.object, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING OBJECT")
    end
    
    print(indent .. "Property:")
    if node.property then
        self:displayNode(node.property, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING PROPERTY")
    end
    
    print(indent .. "Computed: " .. tostring(node.computed or false))
end

function ASTViewer:displayAssignmentExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Operator: " .. (node.operator or "⚠️ MISSING"))
    
    print(indent .. "Left:")
    if node.left then
        self:displayNode(node.left, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
    
    print(indent .. "Right:")
    if node.right then
        self:displayNode(node.right, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
end

function ASTViewer:displayUpdateExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    local position = node.is_prefix and "Prefix" or "Postfix"
    print(indent .. "Type: " .. position .. " UpdateExpression")
    print(indent .. "Operator: " .. (node.operator or "⚠️ MISSING"))
    
    print(indent .. "Argument:")
    if node.argument then
        self:displayNode(node.argument, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
end

function ASTViewer:displayUnaryExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Operator: " .. (node.operator or "⚠️ MISSING"))
    
    print(indent .. "Argument:")
    if node.argument then
        self:displayNode(node.argument, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
end

function ASTViewer:displayDictExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Properties (" .. #node.properties .. "):")
    if #node.properties == 0 then
        print(indent .. "  (empty dictionary)")
    else
        for i, prop in ipairs(node.properties) do
            print(indent .. "  [" .. i .. "]:")
            print(indent .. "    Key:")
            self:displayNode(prop.key, depth + 3)
            print(indent .. "    Value:")
            self:displayNode(prop.value, depth + 3)
        end
    end
end

function ASTViewer:displayArrayExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Elements (" .. #node.elements .. "):")
    if #node.elements == 0 then
        print(indent .. "  (empty array)")
    else
        for i, element in ipairs(node.elements) do
            print(indent .. "  [" .. i .. "]:")
            self:displayNode(element, depth + 2)
        end
    end
end

function ASTViewer:displayVariableDeclaration(node, depth)
    local indent = string.rep("  ", depth)
    print(indent .. "Constant: " .. tostring(node.is_const or false))
    print(indent .. "Declarations (" .. #node.declarations .. "):")
    
    if #node.declarations == 0 then
        print(indent .. "  ⚠️ NO DECLARATIONS")
        return
    end
    if node.tuple_initializer then
        print(indent .. "    Tuple_initializer:")
        self:displayNode(node.tuple_initializer,depth+3)
    end
    
    for i, decl in ipairs(node.declarations) do
        print(indent .. "  [" .. i .. "]:")
        
        -- Display identifier
        if decl.identifier then
            print(indent .. "    Identifier:")
            self:displayNode(decl.identifier, depth + 3)
        else
            print(indent .. "    ⚠️ MISSING IDENTIFIER")
        end
        
        -- Display type annotation
        print(indent .. "    Type: " .. (decl.type_annotation or "⚠️ MISSING"))
        
        -- Display initializer
        if decl.initializer then
            print(indent .. "    Initializer:")
            self:displayNode(decl.initializer, depth + 3)
        else
            print(indent .. "    Initializer: nil")
        end
    end
end

function ASTViewer:isEmptyNode(node)
    -- Check for empty variable declarations
    if node.type == "VariableDeclaration" and (#node.declarations == 0 or not node.declarations[1].identifier) then
        return true
    end

    if node.type == "MemberExpression" and (not node.object or not node.property) then
        return true
    end

    if node.type == "UpdateExpression" and (not node.argument or not node.operator) then
        return true
    end
    
    -- Check for empty assignment expressions
    if node.type == "AssignmentExpression" and (not node.left or not node.right) then
        return true
    end
    
    -- Check for empty expression statements
    if node.type == "ExpressionStatement" and (not node.expression or node.expression == "") then
        return true
    end
    
    -- Check for empty blocks
    if node.type == "BlockStatement" and #node.body == 0 then
        return true
    end
    
    -- Check for empty function declarations
    if node.type == "FunctionDeclaration" then
        if not node.name or not node.return_type or not node.body then
            return true
        end
        if not node.parameters then
            return true
        end
    end
    
    -- Check for empty return statements
    if node.type == "ReturnStatement" then
        if node.argument == "" or (type(node.argument) == "string" and node.argument ~= "nil") then
            return true
        end
    end
    
    -- Check for empty for statements
    if node.type == "ForStatement" then
        if node.is_range_loop then
            return not node.variable or not node.range
        else
            return not node.init and not node.test and not node.update
        end
    end
    
    -- Check for empty class declarations
    if node.type == "ClassDeclaration" and (not node.name or not node.body) then
        return true
    end
    
    return false
end

function ASTViewer:displayNodeContents(node, depth)
    local indent = string.rep("  ", depth)
    print(indent .. "Contents:")
    
    for key, value in pairs(node) do
        if key ~= "type" and key ~= "line" then
            if type(value) == "table" then
                if #value > 0 then
                    print(indent .. "  " .. key .. " (" .. #value .. " items):")
                    for i, item in ipairs(value) do
                        print(indent .. "    [" .. i .. "]:")
                        self:displayNode(item, depth + 3)
                    end
                else
                    print(indent .. "  " .. key .. ": {} (empty table)")
                end
            else
                print(indent .. "  " .. key .. ": " .. tostring(value))
            end
        end
    end
end

function ASTViewer:displayExpressionStatement(node, depth)
    local indent = string.rep("  ", depth)
    
    if not node.expression then
        print(indent .. "Expression: ⚠️ MISSING")
        return
    end
    
    if node.expression == "" then
        print(indent .. "Expression: ⚠️ EMPTY STRING")
        return
    end
    
    print(indent .. "Expression:")
    self:displayNode(node.expression, depth + 1)
end

function ASTViewer:displayBlockStatement(node, depth)
    local indent = string.rep("  ", depth)
    print(indent .. "Statements (" .. #node.body .. "):")
    
    if #node.body == 0 then
        print(indent .. "  ⚠️ NO STATEMENTS IN BLOCK")
        return
    end
    
    for i, stmt in ipairs(node.body) do
        print(indent .. "  [" .. i .. "]:")
        self:displayNode(stmt, depth + 2)
    end
end

function ASTViewer:displayIfStatement(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Test:")
    self:displayNode(node.test, depth + 1)
    
    print(indent .. "Consequent:")
    self:displayNode(node.consequent, depth + 1)
    
    if node.alternate then
        if node.alternate.type == "IfStatement" then
            print(indent .. "ElseIf:")
            self:displayNode(node.alternate, depth + 1)
        else
            print(indent .. "Else:")
            self:displayNode(node.alternate, depth + 1)
        end
    else
        print(indent .. "Alternate: nil")
    end
end

function ASTViewer:displayWhileStatement(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Test:")
    self:displayNode(node.test, depth + 1)
    
    print(indent .. "Body:")
    self:displayNode(node.body, depth + 1)
end

function ASTViewer:displayForStatement(node, depth)
    local indent = string.rep("  ", depth)
    
    if node.is_range_loop then
        print(indent .. "Type: Range-based for loop")
        print(indent .. "Variable:")
        if node.variable then
            print(indent .. "  Type: " .. (node.variable.type or "⚠️ MISSING"))
            print(indent .. "  Name: " .. (node.variable.name or "⚠️ MISSING"))
            if node.variable.identifier then
                self:displayNode(node.variable.identifier, depth + 2)
            end
        else
            print(indent .. "  ⚠️ MISSING VARIABLE")
        end
        print(indent .. "Range:")
        if node.range then
            self:displayNode(node.range, depth + 1)
        else
            print(indent .. "  ⚠️ MISSING RANGE EXPRESSION")
        end
    else
        print(indent .. "Type: C-style for loop")
        print(indent .. "Initializer:")
        if node.init then
            self:displayNode(node.init, depth + 1)
        else
            print(indent .. "  nil (no initializer)")
        end
        
        print(indent .. "Condition:")
        if node.test then
            self:displayNode(node.test, depth + 1)
        else
            print(indent .. "  nil (no condition)")
        end
        
        print(indent .. "Update:")
        if node.update then
            self:displayNode(node.update, depth + 1)
        else
            print(indent .. "  nil (no update)")
        end
    end
    
    print(indent .. "Body:")
    self:displayNode(node.body, depth + 1)
end

function ASTViewer:displayFunction(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Name: " .. (node.name and node.name.name or "⚠️ MISSING"))
    print(indent .. "Return Type: " .. (node.return_type or "⚠️ MISSING"))
    
    -- Display parameters with full details
    print(indent .. "Parameters (" .. #node.parameters .. "):")
    if #node.parameters == 0 then
        print(indent .. "  (no parameters)")
    else
        for i, param in ipairs(node.parameters) do
            print(indent .. "  [" .. i .. "]:")
            print(indent .. "    Name: " .. (param.name or "⚠️ MISSING"))
            print(indent .. "    Type: " .. (param.type or "⚠️ MISSING"))
            
            if param.identifier then
                print(indent .. "    Identifier:")
                self:displayNode(param.identifier, depth + 4)
            else
                print(indent .. "    ⚠️ MISSING IDENTIFIER")
            end
        end
    end
    
    -- Display function body
    print(indent .. "Body:")
    if node.body then
        self:displayNode(node.body, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING BODY")
    end
end

function ASTViewer:displayReturnStatement(node, depth)
    local indent = string.rep("  ", depth)
    
    if node.argument then
        print(indent .. "Argument:")
        self:displayNode(node.argument, depth + 1)
    else
        print(indent .. "Argument: nil (void return)")
    end
end

function ASTViewer:displayCallExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Callee:")
    self:displayNode(node.callee, depth + 1)
    
    print(indent .. "Arguments (" .. #node.arguments .. "):")
    for i, arg in ipairs(node.arguments) do
        print(indent .. "  [" .. i .. "]:")
        self:displayNode(arg, depth + 2)
    end
end

function ASTViewer:displayBinaryExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Operator: " .. (node.operator or "⚠️ MISSING"))
    
    print(indent .. "Left:")
    if node.left then
        self:displayNode(node.left, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
    
    print(indent .. "Right:")
    if node.right then
        self:displayNode(node.right, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
end

function ASTViewer:displayIdentifier(node, depth)
    local indent = string.rep("  ", depth)
    print(indent .. "Name: " .. (node.name or "⚠️ MISSING"))
end

function ASTViewer:displayLiteral(node, depth)
    local indent = string.rep("  ", depth)
    
    local value_str = tostring(node.value or "⚠️ MISSING")
    if node.value == false then value_str = "false" end
    if node.value == true then value_str = "true" end
    if node.value == nil then value_str = "nil" end
    
    local type_str = node.literal_type or "⚠️ MISSING"
    
    -- Handle string escaping for display
    if type_str == "string" then
        value_str = '"' .. value_str:gsub('"', '\\"') .. '"'
    elseif type_str == "char" then
        value_str = "'" .. value_str:gsub("'", "\\'") .. "'"
    end
    
    print(indent .. "Type: " .. type_str)
    print(indent .. "Value: " .. value_str)
end

function ASTViewer:displayGenericNode(node, depth)
    local indent = string.rep("  ", depth)
    
    for key, value in pairs(node) do
        if key ~= "type" and key ~= "line" then
            if type(value) == "table" then
                print(indent .. key .. ":")
                if #value > 0 then
                    for i, item in ipairs(value) do
                        print(indent .. "  [" .. i .. "]:")
                        self:displayNode(item, depth + 2)
                    end
                else
                    print(indent .. "  (empty table)")
                end
            else
                print(indent .. key .. ": " .. tostring(value))
            end
        end
    end
end

function ASTViewer:displayAll(source)
    local Lexer = require("src.lexer")
    local Parser = require("src.parser")
    local lexer = Lexer.new(source)
    local tokens = lexer:scanTokens()
    print("Testing parser with source:")
    print(source)
    print("\nTokens:")
    for i, token in ipairs(tokens) do
        print(string.format("%3d: %-15s '%s' (line %d)", i, token.type, token.lexeme, token.line))
    end
    local start_time = os.clock()
    print("\nParsing...")
    local parser = Parser.new(tokens)
    local success, ast = pcall(function() return parser:parse() end)
    if success then
        print("Parse time: " .. tostring((os.clock() - start_time) * 1000) .. "ms")
        self:display(ast, "Detailed AST Structure")
        start_time = os.clock()
        print("Running Semantic Analysis...")
        local SemanticAnalyzer = require("src.semantic")
        local semantic = SemanticAnalyzer.new()
        local errors = semantic:analyze(ast)

        if #errors > 0 then
            print("Semantic errors found:")
            for _, error_msg in ipairs(errors) do
                print("  - " .. error_msg)
            end
        else
            print("No semantic errors found!")
            print("Took time: " .. tostring((os.clock() - start_time) * 1000) .. "ms")
        end
    else
        print("Parse error: " .. ast)
    end
end

function ASTViewer:displayClassDeclaration(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Name: " .. (node.name and node.name.name or "⚠️ MISSING"))
    
    if node.super_class then
        print(indent .. "Extends: " .. node.super_class.name)
    else
        print(indent .. "Extends: (none)")
    end
    
    print(indent .. "Body Members (" .. #node.body .. "):")
    for i, member in ipairs(node.body) do
        print(indent .. "  [" .. i .. "]:")
        self:displayNode(member, depth + 2)
    end
end

function ASTViewer:displayPropertyDeclaration(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Name: " .. (node.identifier and node.identifier.name or "⚠️ MISSING"))
    print(indent .. "Type: " .. (node.type_annotation or "⚠️ MISSING"))
    print(indent .. "Static: " .. tostring(node.is_static or false))
    
    if node.initializer then
        print(indent .. "Initializer:")
        self:displayNode(node.initializer, depth + 1)
    else
        print(indent .. "Initializer: nil")
    end
end

function ASTViewer:displayMethodDeclaration(node, depth)
    local indent = string.rep("  ", depth)
    
    local method_type = "Method"
    if node.is_constructor then
        method_type = "Constructor"
    elseif node.is_static then
        method_type = "Static Method"
    end
    
    print(indent .. "Type: " .. method_type)
    print(indent .. "Name: " .. (node.name and node.name.name or "⚠️ MISSING"))
    print(indent .. "Return Type: " .. (node.return_type or "void"))
    print(indent .. "Static: " .. tostring(node.is_static or false))
    print(indent .. "Constructor: " .. tostring(node.is_constructor or false))
    
    print(indent .. "Parameters (" .. #node.parameters .. "):")
    for i, param in ipairs(node.parameters) do
        print(indent .. "  [" .. i .. "]: " .. param.name .. " : " .. param.type)
    end
    
    print(indent .. "Body:")
    if node.body then
        self:displayNode(node.body, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
end

function ASTViewer:displayThisExpression(node, depth)
    local indent = string.rep("  ", depth)
    print(indent .. "this")
end

function ASTViewer:displaySuperExpression(node, depth)
    local indent = string.rep("  ", depth)
    print(indent .. "super")
end

function ASTViewer:displayNewExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Callee:")
    if node.callee then
        self:displayNode(node.callee, depth + 1)
    else
        print(indent .. "  ⚠️ MISSING")
    end
    
    print(indent .. "Arguments (" .. #node.arguments .. "):")
    for i, arg in ipairs(node.arguments) do
        print(indent .. "  [" .. i .. "]:")
        self:displayNode(arg, depth + 2)
    end
end

function ASTViewer:displayTupleExpression(node, depth)
    local indent = string.rep("  ", depth)
    
    print(indent .. "Elements (" .. #node.elements .. "):")
    for i, element in ipairs(node.elements) do
        print(indent .. "  [" .. i .. "]:")
        self:displayNode(element, depth + 2)
    end
end

return ASTViewer