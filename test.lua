-- test_parser_advanced.lua
local Lexer = require("src.lexer")
local Parser = require("src.parser")
local ASTViewer = require("util.ast_viewer")
local source = [[
//code
]]

local viewer = ASTViewer.new()
viewer:displayAll(source)
viewer=nil
--[[okay, now, language methods like `int('1') and str(true) and float('1.57'), also length and others for array manipulation.` should those methods be part of language directly or some sort of built-in library?]]