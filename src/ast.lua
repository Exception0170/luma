-- src/ast.lua
-- Abstract Syntax Tree node definitions for Lume

local AST = {}

-- Base node type
function AST.Node(type)
    return {
        type = type,
        line = 0 -- Will be set during parsing
    }
end

-- Expression nodes
function AST.Literal(value, literal_type)
    local node = AST.Node("Literal")
    node.value = value
    node.literal_type = literal_type -- "number", "string", "char", "boolean", "null"
    return node
end

function AST.Identifier(name)
    local node = AST.Node("Identifier")
    node.name = name
    return node
end

function AST.BinaryExpression(left, operator, right)
    local node = AST.Node("BinaryExpression")
    node.left = left
    node.operator = operator
    node.right = right
    return node
end

function AST.UnaryExpression(operator, argument)
    local node = AST.Node("UnaryExpression")
    node.operator = operator
    node.argument = argument
    return node
end

function AST.CallExpression(callee, arguments)
    local node = AST.Node("CallExpression")
    node.callee = callee
    node.arguments = arguments or {}
    return node
end

function AST.MemberExpression(object, property, computed)
    local node = AST.Node("MemberExpression")
    node.object = object
    node.property = property
    node.computed = computed or false -- true for array[index], false for object.property
    return node
end

function AST.ArrayExpression(elements)
    local node = AST.Node("ArrayExpression")
    node.elements = elements or {}
    return node
end

function AST.DictExpression(properties)
    local node = AST.Node("DictExpression")
    node.properties = properties or {} -- {key = AST node, value = AST node}
    return node
end

function AST.AssignmentExpression(left, operator, right)
    local node = AST.Node("AssignmentExpression")
    node.left = left
    node.operator = operator
    node.right = right
    return node
end

function AST.UpdateExpression(operator, argument, is_prefix)
    local node = AST.Node("UpdateExpression")
    node.operator = operator
    node.argument = argument
    node.is_prefix = is_prefix or false  -- true for ++i, false for i++
    return node
end

-- Statement nodes
function AST.VariableDeclaration(declarations, is_const)
    local node = AST.Node("VariableDeclaration")
    node.declarations = declarations or {} -- {identifier, type_annotation, initializer}
    node.is_const = is_const or false
    node.tuple_initializer = nil  -- For tuple assignments: int a, int b = func()
    return node
end

function AST.FunctionDeclaration(name, parameters, return_type, body)
    local node = AST.Node("FunctionDeclaration")
    node.name = name
    node.parameters = parameters or {} -- {name, type}
    node.return_type = return_type
    node.body = body
    return node
end

function AST.BlockStatement(body)
    local node = AST.Node("BlockStatement")
    node.body = body or {}
    return node
end

function AST.ReturnStatement(argument)
    local node = AST.Node("ReturnStatement")
    node.argument = argument
    return node
end

function AST.ExpressionStatement(expression)
    local node = AST.Node("ExpressionStatement")
    node.expression = expression
    return node
end

function AST.IfStatement(test, consequent, alternate)
    local node = AST.Node("IfStatement")
    node.test = test
    node.consequent = consequent
    node.alternate = alternate
    return node
end

function AST.WhileStatement(test, body)
    local node = AST.Node("WhileStatement")
    node.test = test
    node.body = body
    return node
end

-- In ast.lua, update the ForStatement node
function AST.ForStatement(init, test, update, body)
    local node = AST.Node("ForStatement")
    node.init = init        -- C-style: initializer
    node.test = test        -- C-style: condition  
    node.update = update    -- C-style: update
    node.body = body        -- Loop body
    node.variable = nil     -- Range-style: loop variable {type, name, identifier}
    node.range = nil        -- Range-style: range expression
    node.is_range_loop = false  -- Whether this is a range-based loop
    return node
end

-- Add these token types to your lexer (if not already present)
-- You'll need to add these to your lexer's token definitions:
-- STATIC, CONSTRUCTOR, EXTENDS, THIS, SUPER, NEW

-- Update the ClassDeclaration node to be more complete
function AST.ClassDeclaration(name, super_class, body)
    local node = AST.Node("ClassDeclaration")
    node.name = name
    node.super_class = super_class  -- null or Identifier for extends
    node.body = body  -- Array of PropertyDeclaration and MethodDeclaration nodes
    return node
end

-- Make PropertyDeclaration more complete
function AST.PropertyDeclaration(identifier, type_annotation, initializer)
    local node = AST.Node("PropertyDeclaration")
    node.identifier = identifier
    node.type_annotation = type_annotation
    node.initializer = initializer  -- Optional
    node.is_static = false  -- Will be set during parsing
    return node
end

-- Make MethodDeclaration more complete
function AST.MethodDeclaration(name, parameters, return_type, body, is_static, is_constructor)
    local node = AST.Node("MethodDeclaration")
    node.name = name
    node.parameters = parameters or {}
    node.return_type = return_type or "void"
    node.body = body
    node.is_static = is_static or false
    node.is_constructor = is_constructor or false
    return node
end

-- Add SuperExpression node
function AST.SuperExpression()
    local node = AST.Node("SuperExpression")
    return node
end

-- Add ThisExpression node
function AST.ThisExpression()
    local node = AST.Node("ThisExpression")
    return node
end

-- Add NewExpression node
function AST.NewExpression(callee, arguments)
    local node = AST.Node("NewExpression")
    node.callee = callee
    node.arguments = arguments or {}
    return node
end

-- Add BreakStatement node
function AST.BreakStatement()
    local node = AST.Node("BreakStatement")
    return node
end

function AST.ContinueStatement()
    local node = AST.Node("ContinueStatement")
    return node
end

function AST.IncludeStatement(path)
    local node=AST.Node('IncludeStatement')
    node.path=path
    return node
end

-- Add tuple-related AST nodes
function AST.TupleExpression(elements)
    local node = AST.Node("TupleExpression")
    node.elements = elements or {}
    return node
end

function AST.TupleAssignmentExpression(targets, value)
    local node = AST.Node("TupleAssignmentExpression")
    node.targets = targets or {}  -- Array of left-hand side expressions
    node.value = value           -- Right-hand side expression
    return node
end

return AST