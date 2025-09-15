-- debug_call_parsing.lua
local Lexer = require("src.lexer")
local Parser = require("src.parser")

local source = 'print("hi");'

print("Source: " .. source)
print()

-- Tokenize
local lexer = Lexer.new(source)
local tokens = lexer:scanTokens()

print("Tokens:")
for i, token in ipairs(tokens) do
    print(string.format("%3d: %-15s '%s' (line %d)", i, token.type, token.lexeme, token.line))
end
print()

-- Parse with debug output
local parser = Parser.new(tokens)

-- Add debug to parsePrimary to see what it's doing
local originalParsePrimary = parser.parsePrimary
parser.parsePrimary = function(self)
    print("parsePrimary: current token: " .. (self:peek().lexeme or "EOF") .. " (" .. self:peek().type .. ")")
    return originalParsePrimary(self)
end

local originalParseCall = parser.parseCall
parser.parseCall = function(self)
    print("parseCall: current token: " .. (self:peek().lexeme or "EOF") .. " (" .. self:peek().type .. ")")
    return originalParseCall(self)
end

local success, result = pcall(function()
    local expr = parser:parseExpression()
    print("Parsed expression type: " .. (expr and expr.type or "nil"))
    return expr
end)

if success then
    print("Expression parsed successfully")
    if result then
        print("Result type: " .. result.type)
        if result.type == "CallExpression" then
            print("Callee: " .. result.callee.name)
            print("Arguments: " .. #result.arguments)
        end
    end
else
    print("Parse error: " .. result)
end