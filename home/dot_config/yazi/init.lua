require("relative-motions"):setup({ show_numbers = "relative_absolute", show_motion = true })
require("git"):setup()
local ok, copy_file_contents = pcall(require, "copy-file-contents")
if ok then
  copy_file_contents:setup({})
end
