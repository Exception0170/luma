-- src/lexer.lua
-- Tokenizer for Lume programming language

local Lexer = {}
Lexer.__index = Lexer

-- Token types
Lexer.TOKENS = {
    -- Identifiers and literals
    IDENTIFIER = "IDENTIFIER",
    NUMBER = "NUMBER",
    STRING = "STRING",
    CHAR = "CHAR",

    -- Keywords
    TYPE_INT = "TYPE_INT",
    TYPE_FLOAT = "TYPE_FLOAT",
    TYPE_CHAR = "TYPE_CHAR",
    TYPE_STRING = "TYPE_STRING",
    TYPE_BOOL = "TYPE_BOOL",
    TYPE_ANY = "TYPE_ANY",
    VOID = "VOID",
    CONST = "CONST",
    NULL = "NULL",
    TRUE = "TRUE",
    FALSE = "FALSE",
    IF = "IF",
    ELSEIF = "ELSEIF",
    ELSE = "ELSE",
    WHILE = "WHILE",
    DO = "DO",
    FOR = "FOR",
    IN = "IN",
    BREAK = "BREAK",
    CONTINUE = "CONTINUE",
    FUNCTION = "FUNCTION",
    RETURN = "RETURN",
    CLASS = "CLASS",
    EXTENDS = "EXTENDS",
    CONSTRUCTOR = "CONSTRUCTOR",
    SUPER = "SUPER",
    THIS = "THIS",
    NEW = "NEW",
    INCLUDE = "INCLUDE",

    -- Operators
    PLUS = "PLUS",
    MINUS = "MINUS",
    STAR = "STAR",
    SLASH = "SLASH",
    PERCENT = "PERCENT",
    EQUAL = "EQUAL",
    PLUS_EQUAL = "PLUS_EQUAL",
    MINUS_EQUAL = "MINUS_EQUAL",
    STAR_EQUAL = "STAR_EQUAL",
    SLASH_EQUAL = "SLASH_EQUAL",
    EQUAL_EQUAL = "EQUAL_EQUAL",
    BANG = "BANG",
    BANG_EQUAL = "BANG_EQUAL",
    LESS = "LESS",
    LESS_EQUAL = "LESS_EQUAL",
    GREATER = "GREATER",
    GREATER_EQUAL = "GREATER_EQUAL",
    AND = "AND",
    AND2 = "AND2",
    OR = "OR",
    OR2 = "OR2",
    NOT = "NOT",
    PLUS_PLUS = "PLUS_PLUS",
    MINUS_MINUS = "MINUS_MINUS",

    -- Delimiters
    LEFT_PAREN = "LEFT_PAREN",
    RIGHT_PAREN = "RIGHT_PAREN",
    LEFT_BRACE = "LEFT_BRACE",
    RIGHT_BRACE = "RIGHT_BRACE",
    LEFT_BRACKET = "LEFT_BRACKET",
    RIGHT_BRACKET = "RIGHT_BRACKET",
    SEMICOLON = "SEMICOLON",
    COLON = "COLON",
    COMMA = "COMMA",
    DOT = "DOT",

    -- End of file
    EOF = "EOF"
}

-- Keyword lookup table
Lexer.KEYWORDS = {
    ["int"] = Lexer.TOKENS.TYPE_INT,
    ["float"] = Lexer.TOKENS.TYPE_FLOAT,
    ["char"] = Lexer.TOKENS.TYPE_CHAR,
    ["string"] = Lexer.TOKENS.TYPE_STRING,
    ["bool"] = Lexer.TOKENS.TYPE_BOOL,
    ["any"] = Lexer.TOKENS.TYPE_ANY,
    ["void"] = Lexer.TOKENS.VOID,
    ["const"] = Lexer.TOKENS.CONST,
    ["null"] = Lexer.TOKENS.NULL,
    ["true"] = Lexer.TOKENS.TRUE,
    ["false"] = Lexer.TOKENS.FALSE,
    ["if"] = Lexer.TOKENS.IF,
    ["elseif"] = Lexer.TOKENS.ELSEIF,
    ["else"] = Lexer.TOKENS.ELSE,
    ["while"] = Lexer.TOKENS.WHILE,
    ["do"] = Lexer.TOKENS.DO,
    ["for"] = Lexer.TOKENS.FOR,
    ["in"] = Lexer.TOKENS.IN,
    ["function"] = Lexer.TOKENS.FUNCTION,
    ["return"] = Lexer.TOKENS.RETURN,
    ["class"] = Lexer.TOKENS.CLASS,
    ["extends"] = Lexer.TOKENS.EXTENDS,
    ["constructor"] = Lexer.TOKENS.CONSTRUCTOR,
    ["super"] = Lexer.TOKENS.SUPER,
    ["this"] = Lexer.TOKENS.THIS,
    ["new"] = Lexer.TOKENS.NEW,
    ["include"] = Lexer.TOKENS.INCLUDE,
    ["and"] = Lexer.TOKENS.AND,
    ["or"] = Lexer.TOKENS.OR,
    ["not"] = Lexer.TOKENS.NOT,
    ["break"] = Lexer.TOKENS.BREAK,
    ["continue"] = Lexer.TOKENS.CONTINUE
}

function Lexer.new(source)
    local self = setmetatable({}, Lexer)
    self.source = source
    self.tokens = {}
    self.start = 1
    self.current = 1
    self.line = 1
    self.column = 1
    return self
end

-- Helper methods
function Lexer:isAtEnd()
    return self.current > #self.source
end

function Lexer:advance()
    local char = self.source:sub(self.current, self.current)
    self.current = self.current + 1
    if char == '\n' then
        self.line = self.line + 1
        self.column = 1
    else
        self.column = self.column + 1
    end
    return char
end

function Lexer:peek()
    if self:isAtEnd() then return '\0' end
    return self.source:sub(self.current, self.current)
end

function Lexer:peekNext()
    if self.current + 1 > #self.source then return '\0' end
    return self.source:sub(self.current + 1, self.current + 1)
end

function Lexer:match(expected)
    if self:isAtEnd() then return false end
    if self.source:sub(self.current, self.current) ~= expected then
        return false
    end
    self:advance()
    return true
end

function Lexer:makeToken(type, lexeme)
    return {
        type = type,
        lexeme = lexeme or self.source:sub(self.start, self.current - 1),
        line = self.line,
        column = self.column - (#(lexeme or self.source:sub(self.start, self.current - 1)) or 0)
    }
end

function Lexer:scanMultiLineComment()
    while not self:isAtEnd() do
        local c = self:advance()
        if c == '*' and self:match('/') then
            return
        end
    end
    error("Unterminated multi-line comment on line " .. self.line)
end

function Lexer:scanString()
    while self:peek() ~= '"' and not self:isAtEnd() do
        if self:peek() == '\\' then
            self:advance() -- consume the backslash
            if not self:isAtEnd() then
                self:advance() -- consume the escaped character
            end
        else
            if self:peek() == '\n' then
                self.line = self.line + 1
            end
            self:advance()
        end
    end

    if self:isAtEnd() then
        error("Unterminated string on line " .. self.line)
    end

    self:advance() -- Consume the closing '"'

    local value = self.source:sub(self.start + 1, self.current - 2)
    table.insert(self.tokens, self:makeToken(Lexer.TOKENS.STRING, value))
end

function Lexer:scanChar()
    if self:isAtEnd() then
        error("Unterminated character literal on line " .. self.line)
    end
    
    local char = self:advance()
    
    -- Handle escape sequences
    if char == '\\' then
        if self:isAtEnd() then
            error("Unterminated escape sequence on line " .. self.line)
        end
        local escape_char = self:advance()
        local escape_map = {
            n = '\n',
            t = '\t',
            r = '\r',
            ['\\'] = '\\',
            ["'"] = "'",
            ['"'] = '"',
            ['0'] = '\0'
        }
        char = escape_map[escape_char] or escape_char
    end
    
    -- Expect closing single quote
    if self:peek() ~= "'" then
        error("Character literal too long or unterminated on line " .. self.line)
    end
    
    self:advance() -- Consume the closing single quote
    
    table.insert(self.tokens, self:makeToken(Lexer.TOKENS.CHAR, char))
end

function Lexer:scanNumber()
    -- Check for hexadecimal numbers (0x or 0X prefix)
    if self.current - self.start == 1 and self.source:sub(self.start, self.start + 1):lower() == "0x" then
        local nextChar = self:peekNext()
        if nextChar and nextChar:match('[%x]') then
            self:advance() -- consume the '0' (we started at '0', now at 'x')
            self:advance() -- consume the 'x' or 'X'
            
            -- Scan the hexadecimal digits
            while self:peek():match('[%x]') do
                self:advance()
            end
            
            -- Extract the hex string (without 0x prefix)
            local hexString = self.source:sub(self.start + 2, self.current - 1)
            -- Convert to decimal number
            local decimalValue = tonumber(hexString, 16)
            
            if decimalValue then
                table.insert(self.tokens, self:makeToken(Lexer.TOKENS.NUMBER, tostring(decimalValue)))
            else
                error("Invalid hexadecimal number on line " .. self.line)
            end
            return
        end
    end

    -- Regular decimal numbers
    while self:peek():match('%d') do
        self:advance()
    end

    if self:peek() == '.' and self:peekNext():match('%d') then
        self:advance()
        while self:peek():match('%d') do
            self:advance()
        end
    end

    -- Check for scientific notation
    if self:peek():lower() == 'e' then
        self:advance()
        if self:peek() == '+' or self:peek() == '-' then
            self:advance()
        end
        while self:peek():match('%d') do
            self:advance()
        end
    end

    local numberString = self.source:sub(self.start, self.current - 1)
    table.insert(self.tokens, self:makeToken(Lexer.TOKENS.NUMBER, numberString))
end

function Lexer:scanIdentifier()
    while self:peek():match('[%w_]') do
        self:advance()
    end

    local text = self.source:sub(self.start, self.current - 1)
    local type = Lexer.KEYWORDS[text]
    if type then
        table.insert(self.tokens, self:makeToken(type, text))
    else
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.IDENTIFIER, text))
    end
end

function Lexer:skipWhitespace()
    while not self:isAtEnd() do
        local c = self:peek()
        if c == ' ' or c == '\r' or c == '\t' then
            self:advance()
        elseif c == '\n' then
            self:advance()
        else
            break
        end
    end
end

-- Main token scanning method
function Lexer:scanTokens()
    while not self:isAtEnd() do
        self.start = self.current
        self:scanToken()
    end
    table.insert(self.tokens, self:makeToken(Lexer.TOKENS.EOF, ""))
    return self.tokens
end

function Lexer:scanToken()
    local c = self:advance()

    if c == '(' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.LEFT_PAREN))
    elseif c == ')' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.RIGHT_PAREN))
    elseif c == '{' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.LEFT_BRACE))
    elseif c == '}' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.RIGHT_BRACE))
    elseif c == '[' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.LEFT_BRACKET))
    elseif c == ']' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.RIGHT_BRACKET))
    elseif c == ',' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.COMMA))
    elseif c == '.' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.DOT))
    elseif c == '+' then
        if self:match('+') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.PLUS_PLUS))
        elseif self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.PLUS_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.PLUS))
        end
    elseif c == '-' then
        if self:match('-') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.MINUS_MINUS))
        elseif self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.MINUS_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.MINUS))
        end
    elseif c == ';' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.SEMICOLON))
    elseif c == '*' then
        if self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.STAR_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.STAR))
        end
    elseif c == '%' then
        if self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.PERCENT_EQUAL or "PERCENT_EQUAL"))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.PERCENT))
        end
    elseif c == ':' then
        table.insert(self.tokens, self:makeToken(Lexer.TOKENS.COLON))
    elseif c == ' ' or c == '\r' or c == '\t' then
        -- Ignore whitespace (handled in skipWhitespace)
    elseif c == '\n' then
        -- Already handled in advance()
    elseif c == '/' then
        if self:match('/') then
            -- Single-line comment
            while self:peek() ~= '\n' and not self:isAtEnd() do
                self:advance()
            end
        elseif self:match('*') then
            -- Multi-line comment
            self:scanMultiLineComment()
        elseif self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.SLASH_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.SLASH))
        end
    elseif c == '!' then
        if self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.BANG_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.BANG))
        end
    elseif c == '=' then
        if self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.EQUAL_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.EQUAL))
        end
    elseif c == '<' then
        if self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.LESS_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.LESS))
        end
    elseif c == '>' then
        if self:match('=') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.GREATER_EQUAL))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.GREATER))
        end
    elseif c == '&' then
        if self:match('&') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.AND2))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.AND))
        end
    elseif c == '|' then
        if self:match('|') then
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.OR2))
        else
            table.insert(self.tokens, self:makeToken(Lexer.TOKENS.OR))
        end
    elseif c == '"' then
        self:scanString()
    elseif c == "'" then
        self:scanChar()
    elseif c:match('%d') then
        self:scanNumber()
    elseif c:match('[%a_]') then
        self:scanIdentifier()
    else
        error("Unexpected character '" .. c .. "' on line " .. self.line .. ", column " .. (self.column - 1))
    end
end

return Lexer