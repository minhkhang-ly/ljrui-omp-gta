script_name("Menu Lệnh & Chat Tiếng Việt Ljrui-OMP")
script_author("Ljrui-OMP")
script_version("1.2")
script_description("Menu lệnh nhanh Hard Roleplay & khung gõ Chat Tiếng Việt UTF-8 có dấu. /qc")

local imgui = require "mimgui"
local ffi = require "ffi"
local jsoncfg = require "jsoncfg"

local cfg = jsoncfg.load({
  close_after_send = true,
  items = {
    { label = "Bật/Tắt Động Cơ (/dongco)", text = "/dongco" },
    { label = "Bật/Tắt Đèn Pha (/den)", text = "/den" },
    { label = "Khóa/Mở Cửa Xe (/khoaxe)", text = "/khoaxe" },
    { label = "Thắt Dây An Toàn (/dayantoan)", text = "/dayantoan" },
    { label = "Mở Túi Đồ (/tuido)", text = "/tuido" },
    { label = "Thông Tin Nhân Vật (/stats)", text = "/stats" },
    { label = "Xem CMND (/cmnd)", text = "/cmnd" },
    { label = "Gọi Cấp Cứu / Cảnh Sát (/911)", text = "/911" },
    { label = "Sơ Cứu Người Bị Thương (/socuu)", text = "/socuu" },
    { label = "Trợ Giúp (/help)", text = "/help" },
  },
}, "quick_commands")

local show = imgui.new.bool(false)
local editing = imgui.new.bool(false)
local close_after = imgui.new.bool(cfg.close_after_send)
local chat_input = imgui.new.char[256]()
local new_label = imgui.new.char[64]()
local new_text = imgui.new.char[256]()

local function save()
  cfg.close_after_send = close_after[0]
  jsoncfg.save(cfg, "quick_commands")
end

local function send(text)
  if text == nil or text == "" then return end
  if text:sub(1, 1) == "/" then
    sampProcessChatInput(text)
  else
    sampSendChat(text)
  end
end

imgui.OnInitialize(function()
  imgui.GetIO().IniFilename = nil
end)

imgui.OnFrame(function() return show[0] end, function()
  local sw, sh = getScreenResolution()
  local scale = AL_DPI_SCALE or 1.0
  imgui.SetNextWindowPos(imgui.ImVec2(sw * 0.5, sh * 0.26), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0))
  imgui.SetNextWindowSize(imgui.ImVec2(340 * scale, 0), imgui.Cond.FirstUseEver)
  imgui.Begin("Ljrui-OMP • Lệnh Nhanh & Chat Tiếng Việt", show, imgui.WindowFlags.AlwaysAutoResize)

  imgui.TextColored(imgui.ImVec4(0.98, 0.75, 0.14, 1.0), "Chat / Lệnh Tiếng Việt (UTF-8):")
  imgui.PushItemWidth(235 * scale)
  local entered = imgui.InputTextWithHint("##vnchat", "Nhập chat hoặc /lệnh tiếng Việt...", chat_input, 256, imgui.InputTextFlags.EnterReturnsTrue)
  imgui.PopItemWidth()
  imgui.SameLine()
  if imgui.Button("Gửi", imgui.ImVec2(70 * scale, 0)) or entered then
    local msg = ffi.string(chat_input)
    if msg ~= "" then
      send(msg)
      chat_input[0] = 0
      if close_after[0] then
        show[0] = false
      end
    end
  end

  imgui.Separator()

  local remove
  for i, item in ipairs(cfg.items) do
    imgui.PushIDInt(i)
    if imgui.Button(item.label, imgui.ImVec2(editing[0] and 245 * scale or 312 * scale, 34 * scale)) then
      send(item.text)
      if close_after[0] then
        show[0] = false
      end
    end
    if editing[0] then
      imgui.SameLine()
      if imgui.Button("X", imgui.ImVec2(55 * scale, 34 * scale)) then
        remove = i
      end
      imgui.TextDisabled("%s", item.text)
    end
    imgui.PopID()
  end
  if remove then
    table.remove(cfg.items, remove)
    save()
  end

  imgui.Separator()
  imgui.Checkbox("Chỉnh sửa danh sách", editing)
  if editing[0] then
    imgui.InputTextWithHint("##label", "Tên nút hiển thị", new_label, 64)
    imgui.InputTextWithHint("##text", "/lệnh hoặc câu chat", new_text, 256)
    if imgui.Button("Thêm nút mới", imgui.ImVec2(-1, 0)) then
      local label, text = ffi.string(new_label), ffi.string(new_text)
      if text ~= "" then
        cfg.items[#cfg.items + 1] = { label = label ~= "" and label or text, text = text }
        new_label[0], new_text[0] = 0, 0
        save()
      end
    end
    if imgui.Checkbox("Tự đóng sau khi bấm", close_after) then
      save()
    end
  end
  imgui.End()
end)

function main()
  while not isSampAvailable() do
    wait(100)
  end
  sampAddChatMessage("{FBBF24}[Ljrui-OMP]{FFFFFF} Gõ {38BDF8}/qc{FFFFFF} mở Lệnh Nhanh & Chat Tiếng Việt.", -1)
  sampRegisterChatCommand("qc", function()
    show[0] = not show[0]
  end)
  wait(-1)
end
