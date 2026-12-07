-- nvim-cmp source: SystemVerilog keywords and system tasks.
-- The language servers only suggest symbols from your code, not the language's
-- own keywords, so this fills that gap in .sv / .v files.

local keywords = {
    -- blocks / structure
    "module", "endmodule", "interface", "endinterface", "package", "endpackage",
    "program", "endprogram", "class", "endclass", "function", "endfunction",
    "task", "endtask", "generate", "endgenerate", "genvar", "modport",
    "clocking", "endclocking", "covergroup", "endgroup", "coverpoint", "cross",
    "constraint", "property", "endproperty", "sequence", "endsequence",
    "initial", "final", "always", "always_ff", "always_comb", "always_latch",
    "begin", "end", "fork", "join", "join_any", "join_none",
    "import", "export", "extends", "implements", "virtual", "pure", "extern",
    "static", "automatic", "local", "protected", "new", "this", "super", "null",
    -- types / declarations
    "logic", "bit", "byte", "shortint", "int", "longint", "integer", "time",
    "real", "shortreal", "realtime", "string", "chandle", "event", "void",
    "reg", "wire", "tri", "wand", "wor", "supply0", "supply1", "var",
    "signed", "unsigned", "packed", "typedef", "enum", "struct", "union",
    "parameter", "localparam", "specparam", "defparam", "const", "type",
    "input", "output", "inout", "ref", "rand", "randc",
    -- control flow
    "if", "else", "case", "casez", "casex", "endcase", "default", "unique",
    "unique0", "priority", "for", "foreach", "forever", "repeat", "while",
    "do", "break", "continue", "return", "wait", "disable",
    "assign", "deassign", "force", "release",
    "posedge", "negedge", "edge", "or", "and", "iff", "inside", "with",
    "assert", "assume", "cover", "expect",
    -- system tasks / functions
    "$display", "$write", "$strobe", "$monitor", "$sformatf", "$sformat",
    "$finish", "$stop", "$time", "$realtime", "$random", "$urandom",
    "$urandom_range", "$clog2", "$bits", "$size", "$signed", "$unsigned",
    "$countones", "$onehot", "$onehot0", "$isunknown", "$past", "$rose",
    "$fell", "$stable", "$cast", "$readmemh", "$readmemb", "$fopen",
    "$fclose", "$fdisplay", "$fwrite", "$dumpfile", "$dumpvars", "$error",
    "$warning", "$info", "$fatal", "$high", "$low", "$left", "$right",
}

local source = {}

source.new = function()
    return setmetatable({}, { __index = source })
end

source.is_available = function()
    local ft = vim.bo.filetype
    return ft == "systemverilog" or ft == "verilog"
end

source.get_debug_name = function()
    return "sv_keywords"
end

-- Let words start with "$" so "$dis" matches "$display"
source.get_keyword_pattern = function()
    return [[\$\?\k\+]]
end

source.get_trigger_characters = function()
    return { "$" }
end

source.complete = function(_, _, callback)
    local kind = require("cmp").lsp.CompletionItemKind
    local items = {}
    for _, word in ipairs(keywords) do
        items[#items + 1] = {
            label = word,
            kind = word:sub(1, 1) == "$" and kind.Function or kind.Keyword,
        }
    end
    callback({ items = items, isIncomplete = false })
end

return source
