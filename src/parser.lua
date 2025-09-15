-- src/parser.lua
-- Parser for Lume programming language

local AST = require("src.ast")
local Lexer = require("src.lexer")

local Parser = {}
Parser.__index = Parser
Parser.debug=true
function Parser.new(tokens)
    local self = setmetatable({}, Parser)
    self.tokens = tokens
    self.current = 1
    return self
end

-- Helper methods
function Parser:isAtEnd()
    return self:peek().type == Lexer.TOKENS.EOF
end

function Parser:peek()
    return self.tokens[self.current]
end

function Parser:previous()
    return self.tokens[self.current - 1]
end

function Parser:advance()
    if not self:isAtEnd() then
        self.current = self.current + 1
    end
    return self:previous()
end

function Parser:check(type)
    if self:isAtEnd() then return false end
    return self:peek().type == type
end

function Parser:match(types)
    for _, type in ipairs(types) do
        if self:check(type) then
            self:advance()
            return true
        end
    end
    return false
end

function Parser:consume(type, message)
    if self:check(type) then
        return self:advance()
    end
    print(debug.traceback())
    error(message .. " on line " .. self:peek().line)
end

function Parser:error(message)
    if self.debug==true then print(debug.traceback()) end
    error(message .. " on line " .. self:peek().line)
end

-- Main parsing method
function Parser:parse()
    local statements = {}
    while not self:isAtEnd() do
        local stmt = self:parseStatement()
        if stmt then
            table.insert(statements, stmt)
        end
    end
    return statements
end

-- Parse individual statements
-- Replace the parseStatement method in parser.lua
function Parser:parseStatement()
    -- Check if this is the start of a variable declaration (type or 'const')
    if self:match({Lexer.TOKENS.CONST}) then
        return self:parseVariableDeclaration(true)
    end
    
    -- Check if this looks like a variable declaration (type + identifier)
    if self:couldBeVariableDeclaration() then
        return self:parseVariableDeclaration(false)
    end
    if self:isFunctionStart() then
        return self:parseFunctionDeclaration()
    elseif self:match({Lexer.TOKENS.FUNCTION}) then
        return self:parseFunctionDeclaration()
    elseif self:match({Lexer.TOKENS.RETURN}) then
        return self:parseReturnStatement()
    elseif self:match({Lexer.TOKENS.IF}) then
        return self:parseIfStatement()
    elseif self:match({Lexer.TOKENS.WHILE}) then
        return self:parseWhileStatement()
    elseif self:match({Lexer.TOKENS.FOR}) then
        return self:parseForStatement()
    elseif self:match({Lexer.TOKENS.CLASS}) then
        return self:parseClassDeclaration()
    elseif self:match({Lexer.TOKENS.INCLUDE}) then
        return self:parseIncludeStatement()
    elseif self:match({Lexer.TOKENS.BREAK}) then
        return self:parseBreakStatement()
    elseif self:match({Lexer.TOKENS.CONTINUE}) then
        return self:parseContinueStatement()
    elseif self:match({Lexer.TOKENS.LEFT_BRACE}) then
        return self:parseBlock()
    else
        return self:parseExpressionStatement()
    end
end

-- Replace the couldBeVariableDeclaration method
function Parser:couldBeVariableDeclaration()
    local saved_current = self.current
    
    -- Try to parse a type annotation
    local success = pcall(function()
        self:parseTypeAnnotation()
    end)
    
    if not success then
        self.current = saved_current
        return false
    end
    
    -- After the type, we should have an identifier
    if not self:check(Lexer.TOKENS.IDENTIFIER) then
        self.current = saved_current
        return false
    end
    
    -- Check if the next token is '(' - if yes, it's a function declaration
    local next_pos = self.current + 1
    if next_pos <= #self.tokens and self.tokens[next_pos].type == Lexer.TOKENS.LEFT_PAREN then
        self.current = saved_current
        return false  -- This is a function, not a variable
    end
    
    -- Restore position
    self.current = saved_current
    
    return true
end

function Parser:isFunctionStart()
    local current = self.current
    local is_func = false
    
    -- Check if we have a type followed by identifier followed by '('
    if self:isTypeStart() then
        -- Save current position
        local saved_current = self.current
        
        -- Try to parse the type (this advances the current pointer)
        local success = pcall(function()
            self:parseTypeAnnotation(true)
        end)
        
        if success then
            -- Check if next token is identifier followed by '('
            if self:check(Lexer.TOKENS.IDENTIFIER) then
                local next_next = self.current + 1
                if next_next <= #self.tokens and self.tokens[next_next].type == Lexer.TOKENS.LEFT_PAREN then
                    is_func = true
                end
            end
            
            -- Restore position
            self.current = saved_current
        else
            -- Restore position if type parsing failed
            self.current = saved_current
        end
    end
    
    return is_func
end

-- Add this helper method to detect type starts
function Parser:isTypeStart()
    local current = self.current
    
    -- Check for simple types
    if self:check(Lexer.TOKENS.TYPE_INT) or self:check(Lexer.TOKENS.TYPE_FLOAT) or
       self:check(Lexer.TOKENS.TYPE_STRING) or self:check(Lexer.TOKENS.TYPE_CHAR) or
       self:check(Lexer.TOKENS.TYPE_BOOL) or self:check(Lexer.TOKENS.TYPE_ANY) or
       self:check(Lexer.TOKENS.VOID) then
        return true
    end

    -- Check for tuple type start
    if self:check(Lexer.TOKENS.LEFT_PAREN) then
        return true
    end
    
    -- Check for 'array' or 'dict' keywords
    if self:check(Lexer.TOKENS.IDENTIFIER) then
        local identifier = self.tokens[current]
        return identifier.lexeme == "array" or identifier.lexeme == "dict"
    end
    
    -- Check for class names (any identifier could be a class name)
    -- This is important for variable declarations like "Person p = ..."
    if self:check(Lexer.TOKENS.IDENTIFIER) then
        -- Assume any identifier could be a class name for variable declarations
        -- We'll validate this later during semantic analysis
        return true
    end
    
    return false
end
-- Add to parser.lua, replace the current expression parsing methods

-- Expression parsing with precedence
function Parser:parseExpression()
    return self:parseAssignment()
end

function Parser:parseAssignment()
    local expr = self:parseEquality()
    
    -- Check for tuple assignment: a, b, c = expr
    -- First, check if the current expression is an identifier and we have a comma
    if expr.type == "Identifier" and self:match({Lexer.TOKENS.COMMA}) then
        local targets = {expr}
        
        -- Collect all targets in the tuple
        repeat
            local next_expr = self:parseEquality()
            table.insert(targets, next_expr)
        until not self:match({Lexer.TOKENS.COMMA})
        
        -- Now we should have an equals sign
        self:consume(Lexer.TOKENS.EQUAL, "Expect '=' after tuple assignment targets")
        local value = self:parseAssignment()
        return AST.TupleAssignmentExpression(targets, value)
    elseif self:match({Lexer.TOKENS.EQUAL, Lexer.TOKENS.PLUS_EQUAL, 
                  Lexer.TOKENS.MINUS_EQUAL, Lexer.TOKENS.STAR_EQUAL,
                  Lexer.TOKENS.SLASH_EQUAL}) then
        local operator = self:previous()
        local value = self:parseAssignment()
        
        if expr.type == "Identifier" then
            return AST.AssignmentExpression(expr, operator.lexeme, value)
        elseif expr.type == "MemberExpression" then
            return AST.AssignmentExpression(expr, operator.lexeme, value)
        else
            self:error("Invalid assignment target")
        end
    end
    
    return expr
end

function Parser:parseEquality()
    local expr = self:parseComparison()
    
    while self:match({Lexer.TOKENS.EQUAL_EQUAL, Lexer.TOKENS.BANG_EQUAL}) do
        local operator = self:previous()
        local right = self:parseComparison()
        expr = AST.BinaryExpression(expr, operator.lexeme, right)
    end
    
    return expr
end

function Parser:parseComparison()
    local expr = self:parseTerm()
    
    while self:match({Lexer.TOKENS.LESS, Lexer.TOKENS.LESS_EQUAL, 
                     Lexer.TOKENS.GREATER, Lexer.TOKENS.GREATER_EQUAL}) do
        local operator = self:previous()
        local right = self:parseTerm()
        expr = AST.BinaryExpression(expr, operator.lexeme, right)
    end
    
    return expr
end

function Parser:parseTerm()
    local expr = self:parseFactor()
    
    while self:match({Lexer.TOKENS.PLUS, Lexer.TOKENS.MINUS}) do
        local operator = self:previous()
        local right = self:parseFactor()
        expr = AST.BinaryExpression(expr, operator.lexeme, right)
    end
    
    return expr
end

function Parser:parseFactor()
    local expr = self:parseUnary()
    
    while self:match({Lexer.TOKENS.STAR, Lexer.TOKENS.SLASH, Lexer.TOKENS.PERCENT}) do
        local operator = self:previous()
        local right = self:parseUnary()
        expr = AST.BinaryExpression(expr, operator.lexeme, right)
    end
    
    return expr
end

function Parser:parseUnary()
    if self:match({Lexer.TOKENS.BANG, Lexer.TOKENS.MINUS, Lexer.TOKENS.NOT,
                  Lexer.TOKENS.PLUS_PLUS, Lexer.TOKENS.MINUS_MINUS}) then
        local operator = self:previous()
        local right = self:parseUnary()
        
        if operator.type == Lexer.TOKENS.PLUS_PLUS or operator.type == Lexer.TOKENS.MINUS_MINUS then
            return AST.UpdateExpression(operator.lexeme, right, true)  -- prefix
        else
            return AST.UnaryExpression(operator.lexeme, right)
        end
    end
    
    return self:parseCall()
end

-- We need to modify parseCall to handle postfix increment/decrement
-- In parser.lua, update parseCall method to handle chained member expressions
function Parser:parseCall()
    local expr = self:parsePrimary()
    
    while true do
        if self:match({Lexer.TOKENS.LEFT_PAREN}) then
            -- Function call: expr(...)
            expr = self:finishCall(expr)
        elseif self:match({Lexer.TOKENS.LEFT_BRACKET}) then
            -- Array access: expr[index]
            local index = self:parseExpression()
            self:consume(Lexer.TOKENS.RIGHT_BRACKET, "Expect ']' after index")
            expr = AST.MemberExpression(expr, index, true)  -- computed = true
        elseif self:match({Lexer.TOKENS.DOT}) then
            -- Property access: expr.property
            local name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect property name after '.'")
            expr = AST.MemberExpression(expr, AST.Identifier(name.lexeme), false)  -- computed = false
        elseif self:match({Lexer.TOKENS.PLUS_PLUS, Lexer.TOKENS.MINUS_MINUS}) then
            -- Postfix increment/decrement: expr++ or expr--
            local operator = self:previous()
            expr = AST.UpdateExpression(operator.lexeme, expr, false)  -- postfix
        else
            break
        end
    end
    
    return expr
end

function Parser:finishCall(callee)
    local arguments = {}
    if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
        repeat
            table.insert(arguments, self:parseExpression())
        until not self:match({Lexer.TOKENS.COMMA})
    end
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after arguments")
    return AST.CallExpression(callee, arguments)
end

function Parser:parsePrimary()
    if self:match({Lexer.TOKENS.LEFT_PAREN}) then
        -- Check if this is a tuple expression or grouped expression
        local saved_pos = self.current
        local is_tuple = false
        local elements = {}
        
        if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
            -- Parse first element
            table.insert(elements, self:parseExpression())
            
            -- Check for commas indicating a tuple
            while self:match({Lexer.TOKENS.COMMA}) do
                is_tuple = true
                table.insert(elements, self:parseExpression())
            end
        end
        
        if is_tuple then
            self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after tuple elements")
            local node = AST.TupleExpression(elements)
            node.line = self:previous().line
            return node
        else
            -- It's a grouped expression: (expr)
            local expr = self:parseExpression()
            self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after expression")
            expr.line = self:previous().line
            return expr
        end
    elseif self:match({Lexer.TOKENS.NUMBER}) then
        local token = self:previous()
        local node = AST.Literal(tonumber(token.lexeme), "number")
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.NEW}) then
        return self:parseNewExpression()
    elseif self:match({Lexer.TOKENS.STRING}) then
        local token = self:previous()
        local node = AST.Literal(token.lexeme, "string")
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.CHAR}) then
        local token = self:previous()
        local node = AST.Literal(token.lexeme, "char")
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.TRUE}) then
        local token = self:previous()
        local node = AST.Literal(true, "boolean")
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.FALSE}) then
        local token = self:previous()
        local node = AST.Literal(false, "boolean")
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.NULL}) then
        local token = self:previous()
        local node = AST.Literal(nil, "null")
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.IDENTIFIER}) then
        local token = self:previous()
        local node = AST.Identifier(token.lexeme)
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.LEFT_PAREN}) then
        local expr = self:parseExpression()
        self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after expression")
        expr.line = self:previous().line
        return expr
    elseif self:match({Lexer.TOKENS.THIS}) then
        local token = self:previous()
        local node = AST.ThisExpression()
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.SUPER}) then
        local token = self:previous()
        local node = AST.SuperExpression()
        node.line = token.line
        return node
    elseif self:match({Lexer.TOKENS.LEFT_BRACKET}) then
        return self:parseArrayExpression()
    elseif self:match({Lexer.TOKENS.LEFT_BRACE}) then
        return self:parseDictExpression()
    end
    
    self:error("Expect expression")
end

function Parser:parseExpressionStatement()
    local expr = self:parseExpression()
    local line = expr.line or self:previous().line
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after expression")
    local node = AST.ExpressionStatement(expr)
    node.line = expr.line
    return node
end

function Parser:parseVariableDeclaration(is_const)
    local line = self:peek().line
    local declarations={}
    
    -- Parse first declaration
    local type_annotation = self:parseTypeAnnotation()
    local name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect variable name")
    
    -- Check if this is a tuple assignment: int a, int b = func()
    if self:match({Lexer.TOKENS.COMMA}) then
        -- This is a tuple assignment from a function call
        local declarations = {}
        table.insert(declarations, {
            identifier = AST.Identifier(name.lexeme),
            type_annotation = type_annotation,
            initializer = nil
        })
        
        -- Parse the rest of the tuple variables
        repeat
            local next_type = self:parseTypeAnnotation()
            local next_name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect variable name")
            table.insert(declarations, {
                identifier = AST.Identifier(next_name.lexeme),
                type_annotation = next_type,
                initializer = nil
            })
        until not self:match({Lexer.TOKENS.COMMA})
        
        -- Now parse the assignment
        self:consume(Lexer.TOKENS.EQUAL, "Expect '=' after tuple variable declarations")
        local initializer = self:parseExpression()
        
        -- Create a special tuple assignment node
        local node = AST.VariableDeclaration(declarations, is_const)
        node.tuple_initializer = initializer  -- Store the tuple function call
        node.line = line
        
        self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after variable declaration")
        return node
    end
    
    
    -- Parse optional initializer for the last variable
    local initializer = nil
    if self:match({Lexer.TOKENS.EQUAL}) then
        initializer = self:parseExpression()
    end
    
    -- Add the last declaration
    table.insert(declarations, {
        identifier = AST.Identifier(name.lexeme),
        type_annotation = type_annotation,
        initializer = initializer
    })
    
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after variable declaration")
    
    local node = AST.VariableDeclaration(declarations, is_const)
    node.line = line
    return node
end

-- Also make sure the parseNewExpression method is properly handling the parsing
function Parser:parseNewExpression()
    local line = self:previous().line
    local class_name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect class name after 'new'")
    
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after class name")
    
    local arguments = {}
    if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
        repeat
            table.insert(arguments, self:parseExpression())
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after arguments")
    
    local node = AST.NewExpression(AST.Identifier(class_name.lexeme), arguments)
    node.line = line
    return node
end


function Parser:parseTypeAnnotation(allow_void)
     -- Check for tuple type first
    if self:match({Lexer.TOKENS.LEFT_PAREN}) then
        return self:parseTupleTypeAnnotation()
    end
    
    if allow_void == true then
        if self:match({Lexer.TOKENS.VOID}) then
            if self:match({Lexer.TOKENS.LEFT_BRACKET}) then
                self:error("Cannot create array of void type")
            end
            return "void"
        end
    end
    
    -- Parse the base type
    if self:match({Lexer.TOKENS.TYPE_INT, Lexer.TOKENS.TYPE_FLOAT, 
                  Lexer.TOKENS.TYPE_STRING, Lexer.TOKENS.TYPE_CHAR,
                  Lexer.TOKENS.TYPE_BOOL, Lexer.TOKENS.TYPE_ANY}) then
        local base_type = self:previous().lexeme
        
        -- Check for array syntax: type[]
        if self:match({Lexer.TOKENS.LEFT_BRACKET}) then
            self:consume(Lexer.TOKENS.RIGHT_BRACKET, "Expect ']' after array type")
            return base_type .. "[]"  -- Return "int[]", "string[]", etc.
        else
            return base_type  -- Return "int", "string", etc.
        end
        
    -- Handle array and dict types
    elseif self:match({Lexer.TOKENS.IDENTIFIER}) then
        local identifier = self:previous()
        
        if identifier.lexeme == "array" then
            self:consume(Lexer.TOKENS.LESS, "Expect '<' after 'array'")
            local element_type = self:parseTypeAnnotation()
            self:consume(Lexer.TOKENS.GREATER, "Expect '>' after array element type")
            return "array<" .. element_type .. ">"
            
        elseif identifier.lexeme == "dict" then
            self:consume(Lexer.TOKENS.LESS, "Expect '<' after 'dict'")
            local key_type = self:parseTypeAnnotation()
            self:consume(Lexer.TOKENS.COMMA, "Expect ',' between dict key and value types")
            local value_type = self:parseTypeAnnotation()
            self:consume(Lexer.TOKENS.GREATER, "Expect '>' after dict value type")
            return "dict<" .. key_type .. "," .. value_type .. ">"
            
        else
            -- This is a class name or custom type
            local class_name = identifier.lexeme
            
            -- Check for array syntax: ClassName[]
            if self:match({Lexer.TOKENS.LEFT_BRACKET}) then
                self:consume(Lexer.TOKENS.RIGHT_BRACKET, "Expect ']' after array type")
                return class_name .. "[]"
            else
                return class_name
            end
        end
    else
        self:error("Expect type annotation")
    end
end

function Parser:parseTupleTypeAnnotation()
    local types = {}
    
    -- Parse tuple types: (Type, Type, ...)
    if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
        repeat
            table.insert(types, self:parseTypeAnnotation())
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after tuple types")
    
    -- Return tuple type representation
    return "tuple<" .. table.concat(types, ",") .. ">"
end
-- Replace the placeholder parseFunctionDeclaration method
function Parser:parseFunctionDeclaration()
    local line = self:peek().line
    
    -- Parse return type (can be tuple)
    local return_type = "void"
    if self:isTypeStart() or self:check(Lexer.TOKENS.LEFT_PAREN) then
        return_type = self:parseTypeAnnotation(true)
    else
        self:error("Expect return type for function")
    end
    
    -- Parse function name
    local name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect function name")
    
    -- Parse parameters
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after function name")
    local parameters = {}
    
    if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
        repeat
            -- Parse parameter type and name
            local param_type = self:parseTypeAnnotation()
            local param_name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect parameter name")
            
            -- Parse optional default value
            local default_value = nil
            if self:match({Lexer.TOKENS.EQUAL}) then
                default_value = self:parseExpression()
            end
            
            table.insert(parameters, {
                type = param_type,
                name = param_name.lexeme,
                default_value = default_value  -- Add this field
            })
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after parameters")
    
    -- Parse function body
    self:consume(Lexer.TOKENS.LEFT_BRACE, "Expect '{' before function body")
    local body = self:parseBlock()
    
    local node = AST.FunctionDeclaration(
        AST.Identifier(name.lexeme),
        parameters,
        return_type,
        body
    )
    node.line = line
    return node
end

function Parser:parseReturnStatement()
    local token = self:previous()
    local argument = nil
    if not self:check(Lexer.TOKENS.SEMICOLON) then
        argument = self:parseExpression()
    end
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after return value")
    local node = AST.ReturnStatement(argument)
    node.line = token.line
    return node
end

-- Add this method to parse { } blocks
function Parser:parseBlock()
    local line = self:previous().line  -- line of the { token
    local body = {}
    
    while not self:check(Lexer.TOKENS.RIGHT_BRACE) and not self:isAtEnd() do
        local stmt = self:parseStatement()
        if stmt then
            table.insert(body, stmt)
        else
            -- If we can't parse a statement, advance to avoid infinite loop
            self:advance()
        end
    end
    
    self:consume(Lexer.TOKENS.RIGHT_BRACE, "Expect '}' after block")
    
    local node = AST.BlockStatement(body)
    node.line = line
    return node
end

-- Alternative implementation: build branches list
function Parser:parseIfStatement()
    local line = self:previous().line
    
    -- Parse the initial if branch
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after 'if'")
    local test = self:parseExpression()
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after condition")
    
    local consequent = self:parseStatement()
    
    local branches = {
        {test = test, consequent = consequent}
    }
    
    -- Parse elseif branches
    while self:match({Lexer.TOKENS.ELSEIF}) do
        self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after 'elseif'")
        local elseif_test = self:parseExpression()
        self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after elseif condition")
        
        local elseif_consequent = self:parseStatement()
        table.insert(branches, {test = elseif_test, consequent = elseif_consequent})
    end
    
    -- Parse else branch
    local else_consequent = nil
    if self:match({Lexer.TOKENS.ELSE}) then
        else_consequent = self:parseStatement()
    end
    
    -- Build the nested if statement structure
    local node = self:buildIfStatementChain(branches, else_consequent)
    node.line = line
    return node
end

function Parser:buildIfStatementChain(branches, else_consequent)
    -- Build the chain from the end backwards
    local current = else_consequent
    
    for i = #branches, 1, -1 do
        local branch = branches[i]
        current = AST.IfStatement(branch.test, branch.consequent, current)
    end
    
    return current
end

function Parser:parseWhileStatement()
    local line = self:previous().line  -- line of 'while' keyword
    
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after 'while'")
    local test = self:parseExpression()
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after condition")
    
    local body = self:parseStatement()
    
    local node = AST.WhileStatement(test, body)
    node.line = line
    return node
end
-- In parser.lua, replace the placeholder parseForStatement method
-- Most robust implementation
-- Replace the parseForStatement method with a more robust version
function Parser:parseForStatement()
    local line = self:previous().line
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after 'for'")
    
    local init, test, update, variable, range_expr, is_range_loop
    local saved_pos = self.current
    
    -- Try to parse as range-based for loop (for-in)
    local is_range = self:couldBeForInLoop()
    
    if is_range then
        -- Parse for-in loop: for (Type variable in expression)
        local var_type = self:parseTypeAnnotation()
        local var_name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect variable name")
        self:consume(Lexer.TOKENS.IN, "Expect 'in' after variable name")
        
        variable = {
            type = var_type,
            name = var_name.lexeme,
            identifier = AST.Identifier(var_name.lexeme)
        }
        range_expr = self:parseExpression()
        is_range_loop = true
    else
        -- Parse C-style for loop: for (init; test; update)
        is_range_loop = false
        self.current = saved_pos  -- Reset to start of parentheses
        
        if not self:match({Lexer.TOKENS.SEMICOLON}) then
            if self:isTypeStart() then
                init = self:parseVariableDeclaration()
            else
                init = self:parseExpression()
                self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after for loop initializer")
            end
        end
        
        if not self:match({Lexer.TOKENS.SEMICOLON}) then
            test = self:parseExpression()
            self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after for loop condition")
        end
        
        if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
            update = self:parseExpression()
        end
    end
    
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after for loop clauses")
    local body = self:parseStatement()
    
    local node = AST.ForStatement(init, test, update, body)
    node.variable = variable
    node.range = range_expr
    node.is_range_loop = is_range_loop
    node.line = line
    
    return node
end

-- Add helper method to detect for-in loops
function Parser:couldBeForInLoop()
    local saved_current = self.current
    
    -- Check if we have: Type identifier in
    if not self:isTypeStart() then
        self.current = saved_current
        return false
    end
    
    -- Parse the type
    local success = pcall(function()
        self:parseTypeAnnotation()
    end)
    
    if not success then
        self.current = saved_current
        return false
    end
    
    -- Check for identifier followed by 'in'
    if not self:check(Lexer.TOKENS.IDENTIFIER) then
        self.current = saved_current
        return false
    end
    
    self:advance() -- consume identifier
    
    local is_for_in = self:check(Lexer.TOKENS.IN)
    
    -- Restore position
    self.current = saved_current
    
    return is_for_in
end

function Parser:parseBreakStatement()
    local token = self:previous()
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after 'break'")
    local node = AST.BreakStatement()
    node.line = token.line
    return node
end

function Parser:parseContinueStatement()
    local token = self:previous()
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after 'continue'")
    local node = AST.ContinueStatement()
    node.line = token.line
    return node
end

function Parser:parseClassDeclaration()
    local line = self:previous().line
    
    -- Parse class name
    local name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect class name")
    
    -- Parse optional superclass
    local super_class = nil
    if self:match({Lexer.TOKENS.EXTENDS}) then
        super_class = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect superclass name")
        super_class = AST.Identifier(super_class.lexeme)
    end
    
    -- Parse class body
    self:consume(Lexer.TOKENS.LEFT_BRACE, "Expect '{' before class body")
    
    local body = {}
    while not self:check(Lexer.TOKENS.RIGHT_BRACE) and not self:isAtEnd() do
        local member = self:parseClassMember()
        if member then
            table.insert(body, member)
        end
    end
    
    self:consume(Lexer.TOKENS.RIGHT_BRACE, "Expect '}' after class body")
    
    local node = AST.ClassDeclaration(AST.Identifier(name.lexeme), super_class, body)
    node.line = line
    return node
end

-- Replace the parseClassMember method
function Parser:parseClassMember()
    local line = self:peek().line
    local is_static = self:match({Lexer.TOKENS.STATIC})
    
    -- Check if this is a constructor
    if self:match({Lexer.TOKENS.CONSTRUCTOR}) then
        return self:parseConstructor(is_static, line)
    end
    
    -- Save current position to check if this is a method vs field
    local saved_pos = self.current
    
    -- Try to parse as method (type + identifier + '(')
    local is_method = false
    if self:isTypeStart() then
        -- Parse type
        self:parseTypeAnnotation(true)
        
        -- Check if we have identifier followed by '('
        if self:check(Lexer.TOKENS.IDENTIFIER) then
            local next_next = self.current + 1
            if next_next <= #self.tokens and self.tokens[next_next].type == Lexer.TOKENS.LEFT_PAREN then
                is_method = true
            end
        end
    end
    
    -- Restore position
    self.current = saved_pos
    
    if is_method then
        return self:parseMethod(is_static, line)
    else
        return self:parseProperty(is_static, line)
    end
end

-- Add method to parse constructor
function Parser:parseConstructor(is_static, line)
    if is_static then
        self:error("Constructor cannot be static")
    end
    
    -- Parse parameters
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after constructor")
    local parameters = {}
    
    if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
        repeat
            local param_type = self:parseTypeAnnotation()
            local param_name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect parameter name")
            
            table.insert(parameters, {
                type = param_type,
                name = param_name.lexeme
            })
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after parameters")
    
    -- Parse constructor body
    self:consume(Lexer.TOKENS.LEFT_BRACE, "Expect '{' before constructor body")
    local body = self:parseBlock()
    
    local node = AST.MethodDeclaration(
        AST.Identifier("constructor"),
        parameters,
        nil, -- return_type is nil for constructor
        body,
        is_static,
        true -- is_constructor
    )
    node.line = line
    return node
end

-- Add method to parse class methods
function Parser:parseMethod(is_static, line)
    -- Parse return type
    local return_type = self:parseTypeAnnotation(true)
    
    -- Parse method name
    local name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect method name")
    
    -- Parse parameters
    self:consume(Lexer.TOKENS.LEFT_PAREN, "Expect '(' after method name")
    local parameters = {}
    
    if not self:check(Lexer.TOKENS.RIGHT_PAREN) then
        repeat
            local param_type = self:parseTypeAnnotation()
            local param_name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect parameter name")
            
            table.insert(parameters, {
                type = param_type,
                name = param_name.lexeme
            })
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_PAREN, "Expect ')' after parameters")
    
    -- Parse method body
    self:consume(Lexer.TOKENS.LEFT_BRACE, "Expect '{' before method body")
    local body = self:parseBlock()
    
    local node = AST.MethodDeclaration(
        AST.Identifier(name.lexeme),
        parameters,
        return_type,
        body,
        is_static,
        false -- is_constructor
    )
    node.line = line
    return node
end

-- Update the parseProperty method
function Parser:parseProperty(is_static, line)
    -- For class properties, we need to handle both with and without type annotations
    local type_annotation = nil
    
    -- Check if this starts with a type
    if self:isTypeStart() then
        type_annotation = self:parseTypeAnnotation()
    end
    
    -- Parse property name
    local name = self:consume(Lexer.TOKENS.IDENTIFIER, "Expect property name")
    
    -- Parse optional initializer
    local initializer = nil
    if self:match({Lexer.TOKENS.EQUAL}) then
        initializer = self:parseExpression()
    end
    
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after property declaration")
    
    local node = AST.PropertyDeclaration(
        AST.Identifier(name.lexeme),
        type_annotation,
        initializer
    )
    node.is_static = is_static
    node.line = line
    return node
end

function Parser:parseIncludeStatement()
    self:consume(Lexer.TOKENS.STRING, "Expect string after include")
    local path_token = self:previous()
    self:consume(Lexer.TOKENS.SEMICOLON, "Expect ';' after include path")
    local node = AST.IncludeStatement(path_token.lexeme)
    node.line = path_token.line
    return node
end

-- Replace the placeholder array and dict methods
function Parser:parseArrayExpression()
    local line = self:previous().line
    local elements = {}
    
    if not self:check(Lexer.TOKENS.RIGHT_BRACKET) then
        repeat
            table.insert(elements, self:parseExpression())
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_BRACKET, "Expect ']' after array elements")
    
    local node = AST.ArrayExpression(elements)
    node.line = line
    return node
end

function Parser:parseDictExpression()
    local line = self:previous().line
    local properties = {}
    
    if not self:check(Lexer.TOKENS.RIGHT_BRACE) then
        repeat
            local key = self:parseExpression()
            self:consume(Lexer.TOKENS.COLON, "Expect ':' after key in dictionary")
            local value = self:parseExpression()
            properties[#properties + 1] = {key = key, value = value}
        until not self:match({Lexer.TOKENS.COMMA})
    end
    
    self:consume(Lexer.TOKENS.RIGHT_BRACE, "Expect '}' after dictionary properties")
    
    local node = AST.DictExpression(properties)
    node.line = line
    return node
end

return Parser

--undeit me