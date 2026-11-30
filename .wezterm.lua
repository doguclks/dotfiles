local wezterm = require 'wezterm'
local mux = wezterm.mux

-- İşletim Sistemi Tespiti (Windows / macOS / Linux)
local is_windows = wezterm.target_triple:find('windows') ~= nil
local is_mac = wezterm.target_triple:find('darwin') ~= nil

local config = {}

if wezterm.config_builder then
  config = wezterm.config_builder()
end

-- ===================================================================
-- Tema Sistemi (Renk Şemaları)
-- ===================================================================
-- F5 ile açılan tema seçicide listelenen temalar (WezTerm yerleşik şema adları)
local DEFAULT_THEME = 'Tokyo Night'
local DEFAULT_OPACITY = 0.85

local themes = {
  { id = 'Tokyo Night',        label = '🌃 Tokyo Night        — Modern, mavi / mor' },
  { id = 'Catppuccin Mocha',   label = '🐱 Catppuccin Mocha   — Pastel, göz yormayan' },
  { id = 'Kanagawa (Gogh)',    label = '🌊 Kanagawa           — Japon esintili, sıcak tonlar' },
  { id = 'rose-pine',          label = '🌹 Rosé Pine          — Zarif, mor / pembe' },
  { id = 'nord',               label = '❄️  Nord               — Soğuk, sakin, buz mavisi' },
  { id = 'Dracula (Official)', label = '🧛 Dracula            — Canlı, yüksek kontrast' },
  { id = 'GruvboxDark',        label = '🍂 Gruvbox Dark       — Retro, toprak tonları' },
  { id = 'Bright Lights',      label = '💡 Bright Lights      — Önceki tema' },
}

local builtin_schemes = wezterm.color.get_builtin_schemes()

-- Aktif temadan sekme / durum çubuğu renk paletini türetir
local function theme_palette(scheme_name)
  local s = builtin_schemes[scheme_name] or builtin_schemes[DEFAULT_THEME]
  local bg = wezterm.color.parse(s.background)
  local ansi = s.ansi or {}
  local brights = s.brights or ansi
  return {
    bar_bg    = tostring(bg:darken(0.25)),
    tab_bg    = tostring(bg),
    hover_bg  = tostring(bg:lighten(0.06)),
    active_bg = tostring(bg:lighten(0.12)),
    fg        = s.foreground,
    dim       = brights[1] or s.foreground,
    accent    = ansi[5] or s.foreground,
    green     = ansi[3] or s.foreground,
    yellow    = ansi[4] or s.foreground,
    red       = ansi[2] or s.foreground,
  }
end

-- Sekme çubuğu renkleri (yalnızca config.colors.tab_bar; ANSI renkleri temadan gelir)
local function tab_bar_colors(scheme_name)
  local p = theme_palette(scheme_name)
  return {
    background = p.bar_bg,
    active_tab = { bg_color = p.active_bg, fg_color = p.fg },
    inactive_tab = { bg_color = p.tab_bg, fg_color = p.dim },
    inactive_tab_hover = { bg_color = p.hover_bg, fg_color = p.fg },
    new_tab = { bg_color = p.tab_bg, fg_color = p.dim },
    new_tab_hover = { bg_color = p.active_bg, fg_color = p.fg },
  }
end

-- Şeffaflık ve Bulanıklık (Blur) Efekti
-- Not 1: Eski gradyan arka plan kaldırıldı; yerine düz tema rengi kullanılıyor.
-- Not 2: 'Acrylic' arkadaki pencereleri bulanıklaştırır; küçük pencerelerde arkadaki
-- yazılar parça parça sızıyordu. 'Mica' yalnızca duvar kağıdını kullandığı için
-- bu sızıntı olmaz. (F6 ile Mica / Acrylic / Kapalı arasında geçiş yapılabilir.)
local DEFAULT_BACKDROP = 'Mica'
config.window_background_opacity = DEFAULT_OPACITY
config.text_background_opacity = 1.0
if is_windows then
  config.win32_system_backdrop = DEFAULT_BACKDROP
elseif is_mac then
  config.macos_window_background_blur = 20
end

-- Başlangıç Programı ve Çalışma Dizini (Platforma Göre)
if is_windows then
  config.default_prog = { 'C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe' }
  config.default_cwd = 'C:\\Projects'
elseif is_mac then
  -- macOS varsayılan zsh kabuğu ve ~/Projects dizini
  config.default_cwd = wezterm.home_dir .. '/Projects'
end

-- Yazı Tipi (Font) Ayarları: JetBrains Mono
config.font = wezterm.font_with_fallback({
  { family = 'JetBrains Mono' },
  { family = 'Symbols Nerd Font Mono' },
  { family = is_mac and 'Apple Color Emoji' or 'Segoe UI Emoji' },
})
config.font_size = is_mac and 13.0 or 10.0 -- Mac Retina ekranlarda 13pt idealdir
config.color_scheme = DEFAULT_THEME

-- ANSI renkleri seçilen temadan gelir; sekme çubuğu renkleri temadan türetilir
config.colors = {
  tab_bar = tab_bar_colors(DEFAULT_THEME),
}

-- Tab Çubuğu Görünümü (Footer olarak alt kısımda gösterilir, sekmeler gizlenip sadece workspace listelenir)
config.enable_tab_bar = true
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true -- Footer olarak alt kısımda gösterilir
config.show_tabs_in_tab_bar = false -- Sekmeleri gizle, alt çubuğu sadece workspace footer'ı yap
config.show_new_tab_button_in_tab_bar = false -- Yeni sekme (+) butonunu gizle
config.hide_tab_bar_if_only_one_tab = false -- Tek tab veya hiç tab olmasa da footer görünür kalır
config.status_update_interval = 1000 -- Durum çubuğunun (footer) güncellenme sıklığı (1 sn)
config.audible_bell = 'Disabled' -- Sesli uyarı/bildirim kapalı
config.window_padding = {
  left = 0,
  right = 0,
  top = 0,
  bottom = 0,
}

-- Akıllı Sekme (Tab) Başlıkları: Çalışan program, klasör adı, sekme numarası ve zoom durumu
wezterm.on('format-tab-title', function(tab, tabs, panes, config, hover, max_width)
  local is_active = tab.is_active
  local p = theme_palette(config.color_scheme)
  local bg = is_active and p.active_bg or (hover and p.hover_bg or p.tab_bg)
  local fg = is_active and p.fg or (hover and p.fg or p.dim)
  local index_fg = is_active and p.accent or p.dim

  local index = tab.tab_index + 1
  local pane = tab.active_pane

  local title = tab.tab_title
  if not title or #title == 0 then
    -- Çalışan program adını temizle
    local proc = pane.foreground_process_name or ''
    local proc_clean = proc:match("([^/\\]+)$") or ''
    proc_clean = proc_clean:gsub("%.exe$", ""):lower()

    local is_shell = proc_clean == 'powershell' or proc_clean == 'pwsh' or proc_clean == 'zsh' or proc_clean == 'bash' or proc_clean == 'fish'

    local icon = '⚡'
    if proc_clean == 'node' or proc_clean == 'npm' or proc_clean == 'yarn' or proc_clean == 'pnpm' then
      icon = '🟢'
    elseif proc_clean == 'python' or proc_clean == 'py' then
      icon = '🐍'
    elseif proc_clean == 'git' then
      icon = '🐙'
    elseif proc_clean == 'cargo' or proc_clean == 'rustc' then
      icon = '🦀'
    elseif proc_clean == 'nvim' or proc_clean == 'vim' then
      icon = '📝'
    elseif is_shell then
      icon = '⚡'
    elseif proc_clean ~= '' then
      icon = '📟'
    end

    -- Çalışılan klasör adını al
    local dir = ''
    if pane.current_working_dir then
      local path = pane.current_working_dir.file_path or pane.current_working_dir.path or ''
      local base = path:match("([^/\\]+)[/\\]?$")
      if base and #base > 0 then
        dir = base
      end
    end

    if dir ~= '' and proc_clean ~= '' and not is_shell then
      title = icon .. ' ' .. proc_clean .. ' · ' .. dir
    elseif dir ~= '' then
      title = '📁 ' .. dir
    elseif proc_clean ~= '' then
      title = icon .. ' ' .. proc_clean
    else
      title = pane.title or 'terminal'
    end
  end

  -- Pane büyütülmüşse (Zoom) sekmede büyüteç simgesi göster
  if pane.is_zoomed then
    title = title .. ' 🔍'
  end

  return {
    { Background = { Color = bg } },
    { Foreground = { Color = index_fg } },
    { Text = ' ' .. index .. ' ' },
    { Foreground = { Color = fg } },
    { Text = title .. ' ' },
  }
end)

-- ===================================================================
-- Alt Durum Çubuğu (Footer) - Açık Çalışma Alanları (Workspaces) Listesi
-- ===================================================================
-- Header alanındaki workspace, pil ve saat kısımları kaldırıldı.
-- Footer'da tüm açık workspace'ler sıralanır:
-- Aktif olmayanlar gri renkte, aktif olan workspace yeşil renkte gösterilir.
local function get_all_workspaces()
  local list = {}
  local seen = {}
  if mux and mux.get_workspace_names then
    local ok, names = pcall(mux.get_workspace_names)
    if ok and names then
      for _, name in ipairs(names) do
        if not seen[name] then
          seen[name] = true
          table.insert(list, name)
        end
      end
    end
  end
  if #list == 0 and mux and mux.all_windows then
    local ok, wins = pcall(mux.all_windows)
    if ok and wins then
      for _, w in ipairs(wins) do
        local ws = w:get_workspace()
        if ws and not seen[ws] then
          seen[ws] = true
          table.insert(list, ws)
        end
      end
    end
  end
  table.sort(list)
  return list
end

-- Alt + Shift + o: Varsayılan isimle yeni çalışma alanı aç (default, default-2, ...)
local open_default_workspace_action = wezterm.action_callback(function(window, pane)
  local workspaces = get_all_workspaces()
  local target_name = "default"
  local seen = {}
  for _, ws in ipairs(workspaces) do
    seen[ws] = true
  end

  if seen[target_name] then
    local counter = 2
    while seen[string.format("default-%d", counter)] do
      counter = counter + 1
    end
    target_name = string.format("default-%d", counter)
  end

  window:perform_action(
    wezterm.action.SwitchToWorkspace {
      name = target_name,
    },
    pane
  )
end)

-- Alt + Shift + e: Kullanıcının belirleyeceği özel isimle yeni çalışma alanı aç
local create_named_workspace_action = wezterm.action.PromptInputLine {
  description = 'Yeni Çalışma Alanı (Workspace) adını girin:',
  action = wezterm.action_callback(function(window, pane, line)
    if line and #line > 0 then
      window:perform_action(
        wezterm.action.SwitchToWorkspace {
          name = line,
        },
        pane
      )
    end
  end),
}

wezterm.on('update-status', function(window, pane)
  local p = theme_palette(window:effective_config().color_scheme)
  local current_ws = window:active_workspace() or 'default'
  local workspaces = get_all_workspaces()

  -- Eğer liste boşsa en azından aktif olanı ekle
  local found_current = false
  for _, ws in ipairs(workspaces) do
    if ws == current_ws then
      found_current = true
      break
    end
  end
  if not found_current then
    table.insert(workspaces, current_ws)
    table.sort(workspaces)
  end

  local cells = {}

  -- Başlangıç ikonu
  table.insert(cells, { Background = { Color = p.bar_bg } })
  table.insert(cells, { Foreground = { Color = p.dim } })
  table.insert(cells, { Text = ' 🗂️  ' })

  for _, ws in ipairs(workspaces) do
    local is_active = (ws == current_ws)
    if is_active then
      -- Aktif Workspace (Yeşil)
      table.insert(cells, { Background = { Color = p.active_bg } })
      table.insert(cells, { Foreground = { Color = '#50fa7b' } })
      table.insert(cells, { Attribute = { Intensity = 'Bold' } })
      table.insert(cells, { Text = ' ● ' .. ws .. ' ' })
    else
      -- Aktif Olmayan Workspace (Gri)
      table.insert(cells, { Background = { Color = p.bar_bg } })
      table.insert(cells, { Foreground = { Color = '#787c99' } })
      table.insert(cells, { Attribute = { Intensity = 'Normal' } })
      table.insert(cells, { Text = ' ○ ' .. ws .. ' ' })
    end
    -- Boşluk ayırıcı
    table.insert(cells, { Background = { Color = p.bar_bg } })
    table.insert(cells, { Text = ' ' })
  end

  -- Sağ altta göster
  window:set_left_status('')
  window:set_right_status(wezterm.format(cells))
end)

-- Terminal Geçmişini (Scrollback Buffer) Neovim'de Yeni Sekmede Açma Aksiyonu
local open_scrollback_in_nvim = wezterm.action_callback(function(window, pane)
  local text = pane:get_lines_as_text(pane:get_dimensions().scrollback_rows)
  local temp_dir = os.getenv('TEMP') or os.getenv('TMP') or os.getenv('TMPDIR') or '/tmp'
  local name = string.format('%s/wezterm-scrollback-%d.txt', temp_dir:gsub('\\', '/'), os.time())
  local f = io.open(name, 'w+')
  if f then
    f:write(text)
    f:flush()
    f:close()
  end

  window:perform_action(
    wezterm.action.SpawnCommandInNewTab {
      args = { 'nvim', '+', name },
    },
    pane
  )
end)

-- Sekme Yeniden İsimlendirme Aksiyonu (PromptInputLine)
local rename_tab_action = wezterm.action.PromptInputLine {
  description = 'Sekme için yeni isim girin (Varsayılana dönmek için boş bırakıp Enter\'a basın):',
  action = wezterm.action_callback(function(window, pane, line)
    if line then
      window:active_tab():set_title(line)
    end
  end),
}

-- ===================================================================
-- Canlı Tema Seçici (F5) & Şeffaflık Ayarı (Ctrl + Alt + ↑ / ↓)
-- ===================================================================
-- Not: set_config_overrides ile yapılan değişiklikler WezTerm yeniden başlatılınca
-- varsayılana (DEFAULT_THEME / DEFAULT_OPACITY) döner.
local select_theme_action = wezterm.action_callback(function(window, pane)
  local current = window:effective_config().color_scheme
  local choices = {}
  for _, t in ipairs(themes) do
    local mark = (t.id == current) and '  ✔' or ''
    table.insert(choices, { id = t.id, label = t.label .. mark })
  end

  window:perform_action(
    wezterm.action.InputSelector {
      title = '🎨 Tema Seçin (Enter ile anında uygulanır, Esc ile iptal):',
      choices = choices,
      fuzzy = true,
      action = wezterm.action_callback(function(win, p, id, label)
        if not id then return end
        local overrides = win:get_config_overrides() or {}
        overrides.color_scheme = id
        overrides.colors = { tab_bar = tab_bar_colors(id) }
        win:set_config_overrides(overrides)
      end),
    },
    pane
  )
end)

local function adjust_opacity(delta)
  return wezterm.action_callback(function(window, pane)
    local overrides = window:get_config_overrides() or {}
    local current = overrides.window_background_opacity or DEFAULT_OPACITY
    local new = math.max(0.30, math.min(1.0, current + delta))
    overrides.window_background_opacity = math.floor(new * 100 + 0.5) / 100
    window:set_config_overrides(overrides)
  end)
end

local reset_opacity_action = wezterm.action_callback(function(window, pane)
  local overrides = window:get_config_overrides() or {}
  overrides.window_background_opacity = nil
  window:set_config_overrides(overrides)
end)

-- ===================================================================
-- Dinamik Proje Seçici & Çalışma Alanı (Workspace) Otomasyonu
-- ===================================================================
local select_and_open_project_workspace = wezterm.action_callback(function(window, pane)
  local projects_base = is_windows and 'C:/Projects' or (wezterm.home_dir .. '/Projects')
  local choices = {}

  -- C:\Projects klasöründeki alt klasörleri dinamik olarak tara
  local ok, entries = pcall(wezterm.read_dir, projects_base)
  if ok and entries then
    table.sort(entries)
    for _, path in ipairs(entries) do
      local name = path:match("([^/\\]+)[/\\]?$")
      -- Yalnızca klasörleri al (dosyaları ve gizli klasörleri filtrele)
      local is_dir, _ = pcall(wezterm.read_dir, path)
      if is_dir and name and not name:match("^%.") then
        table.insert(choices, {
          id = path,
          label = '📁 ' .. name,
        })
      end
    end
  end

  if #choices == 0 then
    return
  end

  -- Kullanıcıya projeleri seçebileceği Fuzzy InputSelector göster
  window:perform_action(
    wezterm.action.InputSelector {
      title = '🚀 Proje Seçin (Arama yapabilir, Enter ile başlatabilirsiniz):',
      choices = choices,
      fuzzy = true,
      action = wezterm.action_callback(function(win, p, project_path, project_label)
        if not project_path then return end

        local project_name = project_path:match("([^/\\]+)[/\\]?$") or 'dev'
        local mux = wezterm.mux

        -- Eğer bu projenin çalışma alanı zaten açıksa doğrudan oraya geçiş yap
        for _, w in ipairs(mux.all_windows()) do
          if w:get_workspace() == project_name then
            mux.set_active_workspace(project_name)
            return
          end
        end

        -- 1. SEKME: Claude AI (Proje dizininde açılır ve claude CLI otomatik başlar)
        local tab_claude, pane_claude, new_window = mux.spawn_window {
          workspace = project_name,
          cwd = project_path,
        }
        tab_claude:set_title('🤖 Claude')
        pane_claude:send_text("claude\r\n")

        -- 2. SEKME: Proje Kök Dizini (Dosyalar / komutlar için)
        local tab_project, pane_project, _ = new_window:spawn_tab {
          cwd = project_path,
        }
        tab_project:set_title('📁 ' .. project_name)

        -- 3. SEKME: Sunucular (Backend & Frontend için bölünmüş ekran, ikisi de proje kök dizininde)
        local tab_servers, pane_backend, _ = new_window:spawn_tab {
          cwd = project_path,
        }
        tab_servers:set_title('⚡ Sunucular')

        -- Sağ bölme (50/50 Dikey Bölme)
        local pane_frontend = pane_backend:split {
          direction = 'Right',
          cwd = project_path,
        }

        -- İlk sekmeye (Claude) odaklan ve workspace'i aktif yap
        tab_claude:activate()
        mux.set_active_workspace(project_name)
      end),
    },
    pane
  )
end)

-- ===================================================================
-- Çalışma Alanı Kapatma / Sonlandırma (Kill Workspace)
-- ===================================================================
local function kill_workspace_by_name(target_ws, window, pane)
  if not target_ws or #target_ws == 0 then return end

  local ok, all_windows = pcall(mux.all_windows)
  if not ok or not all_windows then return end

  local target_windows = {}
  local other_workspaces = {}
  local seen_others = {}

  for _, w in ipairs(all_windows) do
    local ws = w:get_workspace()
    if ws == target_ws then
      table.insert(target_windows, w)
    elseif ws and #ws > 0 and not seen_others[ws] then
      seen_others[ws] = true
      table.insert(other_workspaces, ws)
    end
  end

  -- Hedef dışında geçilebilecek başka bir workspace belirle
  local next_ws = nil
  for _, ws in ipairs(other_workspaces) do
    if ws == 'default' then
      next_ws = 'default'
      break
    end
  end
  if not next_ws and #other_workspaces > 0 then
    next_ws = other_workspaces[1]
  end

  -- Eğer başka hiçbir workspace kalmıyorsa WezTerm kapanmasın diye 'default' pencere oluştur
  if not next_ws then
    next_ws = 'default'
    pcall(mux.spawn_window, { workspace = next_ws })
  end

  -- Önce hedef olmayan çalışma alanına geç
  pcall(mux.set_active_workspace, next_ws)

  -- Hedef çalışma alanına ait tüm pencerelerdeki panelleri sonlandır
  for _, w in ipairs(target_windows) do
    local tabs_ok, tabs = pcall(function() return w:tabs() end)
    if tabs_ok and tabs then
      for _, tab in ipairs(tabs) do
        local panes_ok, panes = pcall(function() return tab:panes() end)
        if panes_ok and panes then
          for _, p in ipairs(panes) do
            local pid = p:pane_id()
            if pid then
              pcall(wezterm.run_child_process, { 'wezterm', 'cli', 'kill-pane', '--pane-id', tostring(pid) })
            end
          end
        end
      end
    end
  end
end

local kill_workspace_action = wezterm.action_callback(function(window, pane)
  local current_workspace = window:active_workspace()
  local seen = {}
  local choices = {}

  -- İlk seçenek: Aktif çalışma alanını hızlıca kapat
  table.insert(choices, {
    id = current_workspace,
    label = '⚡ Aktif Çalışma Alanını Kapat: [' .. current_workspace .. ']',
  })
  seen[current_workspace] = true

  -- Diğer açık çalışma alanlarını listele
  local ok, all_windows = pcall(mux.all_windows)
  if ok and all_windows then
    for _, w in ipairs(all_windows) do
      local ws = w:get_workspace()
      if ws and #ws > 0 and not seen[ws] then
        seen[ws] = true
        table.insert(choices, {
          id = ws,
          label = '📁 ' .. ws,
        })
      end
    end
  end

  window:perform_action(
    wezterm.action.InputSelector {
      title = '🗑️ Kapatılacak Çalışma Alanını (Workspace) Seçin (Esc ile iptal)',
      choices = choices,
      fuzzy = true,
      action = wezterm.action_callback(function(inner_window, inner_pane, id, label)
        if not id then return end
        kill_workspace_by_name(id, inner_window, inner_pane)
      end),
    },
    pane
  )
end)

-- Komut Paletine (Ctrl + Shift + P) özel aksiyonları ekle
wezterm.on('augment-command-palette', function(window, pane)
  return {
    {
      brief = 'Tema: Renk temasını değiştir (Theme Picker)',
      icon = 'md_palette',
      action = select_theme_action,
    },
    {
      brief = 'Şeffaflık: Varsayılana sıfırla',
      icon = 'md_opacity',
      action = reset_opacity_action,
    },
    {
      brief = 'Workspace: Proje Çalışma Alanı Aç (Claude + Proje + Sunucular)',
      icon = 'md_folder_star',
      action = select_and_open_project_workspace,
    },
    {
      brief = 'Workspace: Çalışma Alanları Arasında Geçiş Yap',
      icon = 'md_view_dashboard',
      action = wezterm.action.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' },
    },
    {
      brief = 'Workspace: Sonraki Çalışma Alanına Geç (Next Workspace)',
      icon = 'md_arrow_right_bold',
      action = wezterm.action.SwitchWorkspaceRelative(1),
    },
    {
      brief = 'Workspace: Önceki Çalışma Alanına Geç (Prev Workspace)',
      icon = 'md_arrow_left_bold',
      action = wezterm.action.SwitchWorkspaceRelative(-1),
    },
    {
      brief = 'Workspace: Varsayılan İsimle Yeni Aç (default, default-2)',
      icon = 'md_folder_plus',
      action = open_default_workspace_action,
    },
    {
      brief = 'Workspace: Özel İsimle Yeni Aç (Custom Name)',
      icon = 'md_folder_edit',
      action = create_named_workspace_action,
    },
    {
      brief = 'Workspace: Çalışma Alanını Kapat (Kill Workspace)',
      icon = 'md_folder_remove',
      action = kill_workspace_action,
    },
    {
      brief = 'Rename tab: Sekmeyi yeniden isimlendir',
      icon = 'md_rename_box',
      action = rename_tab_action,
    },
    {
      brief = 'QuickSelect: Metin / Link / Hash hızlı kopyala',
      icon = 'md_select_drag',
      action = wezterm.action.QuickSelect,
    },
    {
      brief = 'Neovim scrollback: Terminal geçmişini Neovim\'de aç',
      icon = 'md_file_document_edit',
      action = open_scrollback_in_nvim,
    },
  }
end)

-- Kısayollar listesi (Cheat Sheet)
local cheatsheet_choices = {
  -- Görünüm (Tema & Şeffaflık)
  { id = 'theme_picker',  label = '🎨 [F5]                 Tema Seçici (Renk Temasını Anında Değiştir)' },
  { id = 'opacity_up',    label = '🔆 [Ctrl + Alt + ↑]     Şeffaflığı Azalt (Daha Opak)' },
  { id = 'opacity_down',  label = '🔅 [Ctrl + Alt + ↓]     Şeffaflığı Artır (Daha Saydam)' },
  { id = 'opacity_reset', label = '♻️  [Ctrl + Alt + 0]     Şeffaflığı Varsayılana Sıfırla' },

  -- Çalışma Alanları (Workspaces)
  { id = 'project_workspace',      label = '🚀 [F4]                 Proje Çalışma Alanı Aç (Claude + Proje + Sunucular)' },
  { id = 'switch_workspace',       label = '🗂️  [Alt + w]            Çalışma Alanları Listesi (Fuzzy Selector)' },
  { id = 'workspace_next',         label = '➡️  [Alt + Shift + d]    Sonraki Çalışma Alanına Geç (Next Workspace)' },
  { id = 'workspace_prev',         label = '⬅️  [Alt + Shift + s]    Önceki Çalışma Alanına Geç (Prev Workspace)' },
  { id = 'workspace_new_default',  label = '✨ [Alt + Shift + o]    Varsayılan İsimle Yeni Çalışma Alanı Aç' },
  { id = 'workspace_new_named',    label = '✏️  [Alt + Shift + e]    Özel İsimle Yeni Çalışma Alanı Aç' },
  { id = 'kill_workspace',         label = '🗑️  [Alt + d / Alt+Shift+w] Çalışma Alanını Kapat (Kill Workspace)' },

  -- Tab Yönetimi
  { id = 'spawn_tab',      label = '📑 [Ctrl + t]           Yeni Tab Aç' },
  { id = 'rename_tab',     label = '✏️  [Ctrl + Shift + e / F2] Sekmeyi Yeniden İsimlendir' },
  { id = 'close_tab',      label = '🗑️  [Ctrl + Shift + w]   Mevcut Tabı Kapat' },
  { id = 'next_tab',       label = '➡️  [Alt + n / Ctrl + Tab] Sonraki Tab' },
  { id = 'prev_tab',       label = '⬅️  [Alt + p / Ctrl+Shift+Tab] Önceki Tab' },
  { id = 'move_tab_left',  label = '◀️  [Ctrl + Shift + ◄ / PageUp] Tabı Sola Taşı (Yerini Değiştir)' },
  { id = 'move_tab_right', label = '▶️  [Ctrl + Shift + ► / PageDown] Tabı Sağa Taşı (Yerini Değiştir)' },

  -- Hızlı Seçim, Scrollback & Arama
  { id = 'paste',           label = '📋 [Ctrl + v]           Panodan Yapıştır (Wispr Flow Uyumlu)' },
  { id = 'quick_select',    label = '⚡ [Alt + y]            QuickSelect (Metin / Link / Hash Hızlı Kopyala)' },
  { id = 'nvim_scrollback', label = '📝 [F3 / Ctrl + Shift + s] Terminal Geçmişini Neovim\'de Aç' },
  { id = 'zoom_pane',       label = '🔍 [Alt + f]            Mevcut Pane\'e Odaklan / Büyüt (Zoom Toggle)' },
  { id = 'search_mode',     label = '🔎 [Alt + /]            Terminal Geçmişinde Canlı Arama (Search)' },
  { id = 'pane_left',       label = '🧭 [Alt + h]            Pane Gezinme (Sol)' },
  { id = 'pane_down',       label = '🧭 [Alt + j]            Pane Gezinme (Aşağı)' },
  { id = 'pane_up',         label = '🧭 [Alt + k]            Pane Gezinme (Yukarı)' },
  { id = 'pane_right',      label = '🧭 [Alt + l]            Pane Gezinme (Sağ)' },
  { id = 'resize_left',     label = '📏 [Alt + Shift + h]    Pane Boyutlandır (Sola)' },
  { id = 'resize_right',    label = '📏 [Alt + Shift + l]    Pane Boyutlandır (Sağa)' },
  { id = 'resize_down',     label = '📏 [Alt + Shift + j]    Pane Boyutlandır (Aşağı)' },
  { id = 'resize_up',       label = '📏 [Alt + Shift + k]    Pane Boyutlandır (Yukarı)' },
  { id = 'split_v',         label = '🪟 [Alt + v]            Pane Dikey Böl (Yan yana %50)' },
  { id = 'split_s',         label = '🪟 [Alt + s]            Pane Yatay Böl (Alt alta %50)' },
  { id = 'close_pane',      label = '❌ [Alt + x]            Geçerli Pane\'i Kapat' },
  { id = 'fullscreen',      label = '🖥️  [F11]                 Tam Ekran (Aç / Kapat)' },
  { id = 'font_zoom',       label = '🔍 [Ctrl + Fare Tekerleği] Font Yakınlaştır / Uzaklaştır (Ctrl + 0 Sıfırla)' },
  { id = 'palette',         label = '⚙️  [Ctrl + Shift + p]   WezTerm Komut Paleti (Tüm Komutlar)' },
  { id = 'reload',          label = '🔄 [Ctrl + Shift + r]   Ayarları Yeniden Yükle (Reload Config)' },
}

local show_cheatsheet = wezterm.action.InputSelector {
  title = '📋 WezTerm Kısayol Rehberi (Arama yapabilir, Enter ile çalıştırabilir, Esc ile kapatabilirsiniz)',
  choices = cheatsheet_choices,
  fuzzy = true,
  action = wezterm.action_callback(function(window, pane, id, label)
    if not id then return end

    if id == 'theme_picker' then
      window:perform_action(select_theme_action, pane)
    elseif id == 'opacity_up' then
      window:perform_action(adjust_opacity(0.05), pane)
    elseif id == 'opacity_down' then
      window:perform_action(adjust_opacity(-0.05), pane)
    elseif id == 'opacity_reset' then
      window:perform_action(reset_opacity_action, pane)
    elseif id == 'project_workspace' then
      window:perform_action(select_and_open_project_workspace, pane)
    elseif id == 'switch_workspace' then
      window:perform_action(wezterm.action.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' }, pane)
    elseif id == 'workspace_next' then
      window:perform_action(wezterm.action.SwitchWorkspaceRelative(1), pane)
    elseif id == 'workspace_prev' then
      window:perform_action(wezterm.action.SwitchWorkspaceRelative(-1), pane)
    elseif id == 'workspace_new_default' then
      window:perform_action(open_default_workspace_action, pane)
    elseif id == 'workspace_new_named' then
      window:perform_action(create_named_workspace_action, pane)
    elseif id == 'kill_workspace' then
      window:perform_action(kill_workspace_action, pane)
    elseif id == 'spawn_tab' then
      window:perform_action(wezterm.action.SpawnTab 'CurrentPaneDomain', pane)
    elseif id == 'rename_tab' then
      window:perform_action(rename_tab_action, pane)
    elseif id == 'close_tab' then
      window:perform_action(wezterm.action.CloseCurrentTab { confirm = false }, pane)
    elseif id == 'next_tab' then
      window:perform_action(wezterm.action.ActivateTabRelative(1), pane)
    elseif id == 'prev_tab' then
      window:perform_action(wezterm.action.ActivateTabRelative(-1), pane)
    elseif id == 'move_tab_left' then
      window:perform_action(wezterm.action.MoveTabRelative(-1), pane)
    elseif id == 'move_tab_right' then
      window:perform_action(wezterm.action.MoveTabRelative(1), pane)
    elseif id == 'paste' then
      window:perform_action(wezterm.action.PasteFrom 'Clipboard', pane)
    elseif id == 'quick_select' then
      window:perform_action(wezterm.action.QuickSelect, pane)
    elseif id == 'nvim_scrollback' then
      window:perform_action(open_scrollback_in_nvim, pane)
    elseif id == 'zoom_pane' then
      window:perform_action(wezterm.action.TogglePaneZoomState, pane)
    elseif id == 'search_mode' then
      window:perform_action(wezterm.action.Search 'CurrentSelectionOrEmptyString', pane)
    elseif id == 'pane_left' then
      window:perform_action(wezterm.action.ActivatePaneDirection 'Left', pane)
    elseif id == 'pane_down' then
      window:perform_action(wezterm.action.ActivatePaneDirection 'Down', pane)
    elseif id == 'pane_up' then
      window:perform_action(wezterm.action.ActivatePaneDirection 'Up', pane)
    elseif id == 'pane_right' then
      window:perform_action(wezterm.action.ActivatePaneDirection 'Right', pane)
    elseif id == 'resize_left' then
      window:perform_action(wezterm.action.AdjustPaneSize { 'Left', 5 }, pane)
    elseif id == 'resize_down' then
      window:perform_action(wezterm.action.AdjustPaneSize { 'Down', 5 }, pane)
    elseif id == 'resize_up' then
      window:perform_action(wezterm.action.AdjustPaneSize { 'Up', 5 }, pane)
    elseif id == 'resize_right' then
      window:perform_action(wezterm.action.AdjustPaneSize { 'Right', 5 }, pane)
    elseif id == 'split_v' or id == 'split_right' then
      window:perform_action(wezterm.action.SplitPane { direction = 'Right', size = { Percent = 50 } }, pane)
    elseif id == 'split_s' or id == 'split_down' then
      window:perform_action(wezterm.action.SplitPane { direction = 'Down', size = { Percent = 50 } }, pane)
    elseif id == 'split_left' then
      window:perform_action(wezterm.action.SplitPane { direction = 'Left', size = { Percent = 50 } }, pane)
    elseif id == 'split_up' then
      window:perform_action(wezterm.action.SplitPane { direction = 'Up', size = { Percent = 50 } }, pane)
    elseif id == 'close_pane' then
      window:perform_action(wezterm.action.CloseCurrentPane { confirm = false }, pane)
    elseif id == 'fullscreen' then
      window:perform_action(wezterm.action.ToggleFullScreen, pane)
    elseif id == 'font_zoom' then
      window:perform_action(wezterm.action.ResetFontSize, pane)
    elseif id == 'palette' then
      window:perform_action(wezterm.action.ActivateCommandPalette, pane)
    elseif id == 'reload' then
      window:perform_action(wezterm.action.ReloadConfiguration, pane)
    end
  end),
}

-- Fare ile kısayol rehberini açma (Ctrl + Sağ Tık) ve Font Büyütme/Küçültme (Ctrl + Fare Tekerleği)
config.mouse_bindings = {
  {
    event = { Down = { streak = 1, button = 'Right' } },
    mods = 'CTRL',
    action = show_cheatsheet,
  },
  -- Ctrl + Fare Tekerleği Yukarı: Font Yakınlaştır (Zoom In)
  {
    event = { Down = { streak = 1, button = { WheelUp = 1 } } },
    mods = 'CTRL',
    action = wezterm.action.IncreaseFontSize,
  },
  -- Ctrl + Fare Tekerleği Aşağı: Font Uzaklaştır (Zoom Out)
  {
    event = { Down = { streak = 1, button = { WheelDown = 1 } } },
    mods = 'CTRL',
    action = wezterm.action.DecreaseFontSize,
  },
}

config.keys = {

  -- Görünüm: Tema Seçici & Şeffaflık Ayarı
  { key = "F5",         mods = "NONE",     action = select_theme_action },
  { key = "UpArrow",    mods = "CTRL|ALT", action = adjust_opacity(0.05) },
  { key = "DownArrow",  mods = "CTRL|ALT", action = adjust_opacity(-0.05) },
  { key = "0",          mods = "CTRL|ALT", action = reset_opacity_action },

  -- Pano / Kopyala & Yapıştır (Wispr Flow sesli yazma ve standart Windows Ctrl+V desteği)
  {
    key = "v",
    mods = "CTRL",
    action = wezterm.action.PasteFrom "Clipboard",
  },
  {
    key = "v",
    mods = "CTRL|SHIFT",
    action = wezterm.action.PasteFrom "Clipboard",
  },
  {
    key = "c",
    mods = "CTRL|SHIFT",
    action = wezterm.action.CopyTo "Clipboard",
  },

  -- Proje Çalışma Alanı (Workspace) Yönetimi
  {
    key = "F4",
    mods = "NONE",
    action = select_and_open_project_workspace,
  },
  {
    key = "w",
    mods = "ALT",
    action = wezterm.action.ShowLauncherArgs { flags = "FUZZY|WORKSPACES" },
  },
  {
    key = "w",
    mods = "ALT|SHIFT",
    action = kill_workspace_action,
  },
  {
    key = "W",
    mods = "ALT|SHIFT",
    action = kill_workspace_action,
  },
  {
    key = "W",
    mods = "ALT",
    action = kill_workspace_action,
  },
  {
    key = "d",
    mods = "ALT",
    action = kill_workspace_action,
  },

  -- Çalışma Alanları (Workspace) İleri / Geri Gezinme:
  -- Alt + Shift + d: İleri (Sonraki Çalışma Alanı)
  -- Alt + Shift + s: Geri (Önceki Çalışma Alanı)
  { key = "d", mods = "ALT|SHIFT", action = wezterm.action.SwitchWorkspaceRelative(1) },
  { key = "D", mods = "ALT|SHIFT", action = wezterm.action.SwitchWorkspaceRelative(1) },
  { key = "s", mods = "ALT|SHIFT", action = wezterm.action.SwitchWorkspaceRelative(-1) },
  { key = "S", mods = "ALT|SHIFT", action = wezterm.action.SwitchWorkspaceRelative(-1) },
  { key = "[", mods = "ALT", action = wezterm.action.SwitchWorkspaceRelative(-1) },
  { key = "]", mods = "ALT", action = wezterm.action.SwitchWorkspaceRelative(1) },

  -- Yeni Çalışma Alanı Açma (Workspaces Creation):
  -- Alt + Shift + o: Varsayılan isimle aç (default, default-2, ...)
  -- Alt + Shift + e: İstenen özel isimle aç (PromptInputLine)
  { key = "o", mods = "ALT|SHIFT", action = open_default_workspace_action },
  { key = "O", mods = "ALT|SHIFT", action = open_default_workspace_action },
  { key = "e", mods = "ALT|SHIFT", action = create_named_workspace_action },
  { key = "E", mods = "ALT|SHIFT", action = create_named_workspace_action },

  -- Kısayolları Görme Rehberi (Cheat Sheet) & Komut Paleti
  {
    key = "F1",
    mods = "NONE",
    action = show_cheatsheet,
  },
  {
    key = "?",
    mods = "CTRL|SHIFT",
    action = show_cheatsheet,
  },
  {
    key = "p",
    mods = "CTRL|SHIFT",
    action = wezterm.action.ActivateCommandPalette,
  },
  {
    key = "r",
    mods = "CTRL|SHIFT",
    action = wezterm.action.ReloadConfiguration,
  },

  -- Tab Yönetimi (Yeni Tab Açma, Kapatma ve Gezinme)
  {
    key = "t",
    mods = "CTRL",
    action = wezterm.action.SpawnTab "CurrentPaneDomain",
  },
  {
    key = "t",
    mods = "CTRL|SHIFT",
    action = wezterm.action.SpawnTab "CurrentPaneDomain",
  },
  -- Sekme İsimlendirme (Rename Tab)
  {
    key = "F2",
    mods = "NONE",
    action = rename_tab_action,
  },
  {
    key = "e",
    mods = "CTRL|SHIFT",
    action = rename_tab_action,
  },
  -- Tab Kapatma (Vim'deki Ctrl+W kelime silme ve pencere gezinmesi ile çakışmaması için sadece Ctrl+Shift+W kullanılır)
  {
    key = "w",
    mods = "CTRL|SHIFT",
    action = wezterm.action.CloseCurrentTab { confirm = false },
  },
  {
    key = "Tab",
    mods = "CTRL",
    action = wezterm.action.ActivateTabRelative(1),
  },
  {
    key = "Tab",
    mods = "CTRL|SHIFT",
    action = wezterm.action.ActivateTabRelative(-1),
  },
  -- Ergonomik Sekme (Tab) Gezinmesi: Alt + n (Sonraki) & Alt + p (Önceki)
  {
    key = "n",
    mods = "ALT",
    action = wezterm.action.ActivateTabRelative(1),
  },
  {
    key = "p",
    mods = "ALT",
    action = wezterm.action.ActivateTabRelative(-1),
  },

  -- Tab Sıralamasını Değiştirme (Tabları Sola / Sağa Taşıma)
  {
    key = "LeftArrow",
    mods = "CTRL|SHIFT",
    action = wezterm.action.MoveTabRelative(-1),
  },
  {
    key = "RightArrow",
    mods = "CTRL|SHIFT",
    action = wezterm.action.MoveTabRelative(1),
  },
  {
    key = "PageUp",
    mods = "CTRL|SHIFT",
    action = wezterm.action.MoveTabRelative(-1),
  },
  {
    key = "PageDown",
    mods = "CTRL|SHIFT",
    action = wezterm.action.MoveTabRelative(1),
  },

  -- QuickSelect Modu (URL, Hash, Dosya Yolu Hızlı Kopyalama): Alt + y (Ergonomik) & Ctrl + Shift + Space
  {
    key = "y",
    mods = "ALT",
    action = wezterm.action.QuickSelect,
  },
  {
    key = "Space",
    mods = "CTRL|SHIFT",
    action = wezterm.action.QuickSelect,
  },

  -- Terminal Geçmişini (Scrollback) Neovim'de Açma
  {
    key = "F3",
    mods = "NONE",
    action = open_scrollback_in_nvim,
  },
  {
    key = "s",
    mods = "CTRL|SHIFT",
    action = open_scrollback_in_nvim,
  },

  -- Ctrl + 1..9 ile varsayılan sekme geçişlerini devre dışı bırak
  { key = "1", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "2", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "3", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "4", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "5", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "6", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "7", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "8", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },
  { key = "9", mods = "CTRL", action = wezterm.action.DisableDefaultAssignment },

  -- Pane Zoom & Terminal Arama (Search Mode)
  -- İstenen özellik: Aktif ekranı tek tab gibi büyütür, diğerlerini arkada tutar; tekrar basınca eski haline döner
  {
    key = "f",
    mods = "ALT",
    action = wezterm.action.TogglePaneZoomState,
  },
  -- WezTerm'ün varsayılan Ctrl+Shift+z zoom kısayolunu kapat
  { key = "z", mods = "CTRL|SHIFT", action = wezterm.action.DisableDefaultAssignment },
  { key = "Z", mods = "CTRL|SHIFT", action = wezterm.action.DisableDefaultAssignment },
  { key = "Z", mods = "CTRL",       action = wezterm.action.DisableDefaultAssignment },
  -- Canlı Arama: Alt + / (Ergonomik) & Ctrl + Shift + f
  {
    key = "/",
    mods = "ALT",
    action = wezterm.action.Search "CurrentSelectionOrEmptyString",
  },
  {
    key = "f",
    mods = "CTRL|SHIFT",
    action = wezterm.action.Search "CurrentSelectionOrEmptyString",
  },

  -- Pane navigation (Vim style: Alt + h/j/k/l)
  {
    key = "h",
    mods = "ALT",
    action = wezterm.action.ActivatePaneDirection "Left",
  },
  {
    key = "j",
    mods = "ALT",
    action = wezterm.action.ActivatePaneDirection "Down",
  },
  {
    key = "k",
    mods = "ALT",
    action = wezterm.action.ActivatePaneDirection "Up",
  },
  {
    key = "l",
    mods = "ALT",
    action = wezterm.action.ActivatePaneDirection "Right",
  },

  -- Pane Boyutlandırma: Alt + Shift + h/j/k/l (sol/aşağı/yukarı/sağ)
  { key = "j", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Down", 4 } },
  { key = "J", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Down", 4 } },
  { key = "k", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Up", 4 } },
  { key = "K", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Up", 4 } },
  { key = "h", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Left", 4 } },
  { key = "H", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Left", 4 } },
  { key = "l", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Right", 4 } },
  { key = "L", mods = "ALT|SHIFT", action = wezterm.action.AdjustPaneSize { "Right", 4 } },
  -- Pane resize (Shift ile büyüt/küçült - Klasik kombinasyon)
  {
    key = "h",
    mods = "CTRL|SHIFT",
    action = wezterm.action.AdjustPaneSize { "Left", 5 },
  },
  {
    key = "j",
    mods = "CTRL|SHIFT",
    action = wezterm.action.AdjustPaneSize { "Down", 5 },
  },
  {
    key = "k",
    mods = "CTRL|SHIFT",
    action = wezterm.action.AdjustPaneSize { "Up", 5 },
  },
  {
    key = "l",
    mods = "CTRL|SHIFT",
    action = wezterm.action.AdjustPaneSize { "Right", 5 },
  },

  -- Ergonomik Pane Bölme (Split): Alt + v (Dikey / Yan yana) & Alt + s (Yatay / Alt alta)
  {
    key = "v",
    mods = "ALT",
    action = wezterm.action.SplitPane {
      direction = "Right",
      size = { Percent = 50 },
    },
  },
  {
    key = "s",
    mods = "ALT",
    action = wezterm.action.SplitPane {
      direction = "Down",
      size = { Percent = 50 },
    },
  },
  -- Ergonomik Pane Kapatma: Alt + x
  {
    key = "x",
    mods = "ALT",
    action = wezterm.action.CloseCurrentPane { confirm = false },
  },
  -- Klasik Pane split & close kombinasyonları (Geriye uyumluluk için korundu)
  {
    key = "h",
    mods = "CTRL|ALT",
    action = wezterm.action.SplitPane {
      direction = "Left",
      size = {Percent = 50},
    },
  },
  {
    key = "j",
    mods = "CTRL|ALT",
    action = wezterm.action.SplitPane {
      direction = "Down",
      size = {Percent = 50},
    },
  },
  {
    key = "k",
    mods = "CTRL|ALT",
    action = wezterm.action.SplitPane {
      direction = "Up",
      size = {Percent = 50},
    },
  },
  {
    key = "l",
    mods = "CTRL|ALT",
    action = wezterm.action.SplitPane {
      direction = "Right",
      size = {Percent = 50},
    },
  },

  -- Pane kapatma (Klasik)
  {
    key = "x",
    mods = "CTRL|ALT",
    action = wezterm.action.CloseCurrentPane {confirm = false},
  },

  -- Tam ekran (Pencereyi tam ekran yapma / kapatma)
  {
    key = "F11",
    mods = "NONE",
    action = wezterm.action.ToggleFullScreen,
  },
}

-- macOS Sistemine Özel Command (CMD) Kısayolları
if is_mac then
  -- Pano Kısayolları
  table.insert(config.keys, { key = 'v', mods = 'CMD', action = wezterm.action.PasteFrom 'Clipboard' })
  table.insert(config.keys, { key = 'c', mods = 'CMD', action = wezterm.action.CopyTo 'Clipboard' })

  -- Sekme yönetimi
  table.insert(config.keys, { key = 't', mods = 'CMD', action = wezterm.action.SpawnTab 'CurrentPaneDomain' })
  table.insert(config.keys, { key = 'w', mods = 'CMD', action = wezterm.action.CloseCurrentTab { confirm = false } })
  table.insert(config.keys, { key = 'e', mods = 'CMD|SHIFT', action = rename_tab_action })
  table.insert(config.keys, { key = '[', mods = 'CMD|SHIFT', action = wezterm.action.ActivateTabRelative(-1) })
  table.insert(config.keys, { key = ']', mods = 'CMD|SHIFT', action = wezterm.action.ActivateTabRelative(1) })
  table.insert(config.keys, { key = 'LeftArrow', mods = 'CMD|SHIFT', action = wezterm.action.MoveTabRelative(-1) })
  table.insert(config.keys, { key = 'RightArrow', mods = 'CMD|SHIFT', action = wezterm.action.MoveTabRelative(1) })
  table.insert(config.keys, { key = 'Space', mods = 'CMD|SHIFT', action = wezterm.action.QuickSelect })
  table.insert(config.keys, { key = 's', mods = 'CMD|SHIFT', action = open_scrollback_in_nvim })
  table.insert(config.keys, { key = 'F3', mods = 'NONE', action = open_scrollback_in_nvim })

  -- Sekmelere doğrudan zıplama (Cmd + 1..9)
  for i = 1, 9 do
    table.insert(config.keys, { key = tostring(i), mods = 'CMD', action = wezterm.action.ActivateTab(i - 1) })
  end

  -- Arama, Palet, Yenileme ve Tam Ekran
  table.insert(config.keys, { key = 'f', mods = 'CMD', action = wezterm.action.Search 'CurrentSelectionOrEmptyString' })
  table.insert(config.keys, { key = 'p', mods = 'CMD|SHIFT', action = wezterm.action.ActivateCommandPalette })
  table.insert(config.keys, { key = 'r', mods = 'CMD|SHIFT', action = wezterm.action.ReloadConfiguration })
  table.insert(config.keys, { key = 'f', mods = 'CMD|CTRL', action = wezterm.action.ToggleFullScreen })
  table.insert(config.keys, { key = 'z', mods = 'CMD|SHIFT', action = wezterm.action.TogglePaneZoomState })

  -- macOS Cmd + Shift + d / s ile ileri / geri çalışma alanı geçişi ve yeni açma
  table.insert(config.keys, { key = 'd', mods = 'CMD|SHIFT', action = wezterm.action.SwitchWorkspaceRelative(1) })
  table.insert(config.keys, { key = 's', mods = 'CMD|SHIFT', action = wezterm.action.SwitchWorkspaceRelative(-1) })
  table.insert(config.keys, { key = 'o', mods = 'CMD|SHIFT', action = open_default_workspace_action })
  table.insert(config.keys, { key = 'e', mods = 'CMD|SHIFT', action = create_named_workspace_action })

  -- macOS Cmd + Fare Tekerleği ile Font Yakınlaştırma
  table.insert(config.mouse_bindings, {
    event = { Down = { streak = 1, button = { WheelUp = 1 } } },
    mods = 'CMD',
    action = wezterm.action.IncreaseFontSize,
  })
  table.insert(config.mouse_bindings, {
    event = { Down = { streak = 1, button = { WheelDown = 1 } } },
    mods = 'CMD',
    action = wezterm.action.DecreaseFontSize,
  })
end

return config
