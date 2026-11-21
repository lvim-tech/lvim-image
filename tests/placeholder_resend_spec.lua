-- A panel that rewrites its lines (leaving the input of the picker, the next keystroke) needs the placeholder GRID back,
-- not the picture sent to the terminal again: sending it again makes the terminal redraw it — the picture blinks.

local placement = require("lvim-image.placement")

describe("lvim-image: a placement's image is sent once")

--- An image with just what a placement asks of it; `sends` counts the commands that reach the terminal.
local function fake_image()
    local img = { id = 4242, w = 100, h = 50, sent = false, sends = 0 }
    function img:cells(w, h)
        return math.min(w, 10), math.min(h, 5)
    end
    function img:can_placeholder()
        return true
    end
    function img:show_virtual()
        self.sends = self.sends + 1
    end
    -- what a terminal without placeholders (the test's) asks of it while the placement is made
    function img:transmit() end
    function img:place_at() end
    return img
end

local function open()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_open_win(buf, false, { relative = "editor", row = 1, col = 1, width = 30, height = 12 })
    local win = vim.fn.win_findbuf(buf)[1]
    return buf, win
end

it("the grid comes back as often as asked, the image goes out once", function()
    local buf, win = open()
    local img = fake_image()
    local pl = placement.new(img, { buf = buf, win = win, max_w = 30, max_h = 12 })
    pl.mode = "placeholder"
    pl:render_placeholder()
    eq(1, img.sends)
    local grid = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    -- the panel rewrote its lines: the grid is gone ...
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "facts" })
    vim.bo[buf].modifiable = false
    -- ... and comes back, without the picture being sent again
    pl:render_placeholder()
    pl:render_placeholder()
    eq(1, img.sends)
    eq(grid, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
end)

it("a new size, a deleted image or `force` sends it again", function()
    local buf, win = open()
    local img = fake_image()
    local pl = placement.new(img, { buf = buf, win = win, max_w = 30, max_h = 12 })
    pl.mode = "placeholder"
    pl:render_placeholder()
    pl.cols = pl.cols - 1 -- the window was resized
    pl:render_placeholder()
    eq(2, img.sends)
    img.sent = false -- image:delete()
    pl:render_placeholder()
    eq(3, img.sends)
    pl:render_placeholder(true)
    eq(4, img.sends)
end)
