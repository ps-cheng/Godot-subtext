# UI 說明：版面、字體、字級

介面的顏色、字體、字級、斷點**全部集中在 `scripts/ui/ui_theme.gd`**。
劇本相關的語法（時間、角色外觀、檔案類型）在 `docs/寫作指南.md`。

---

## 響應式版面（像網頁一樣重新排版）

視窗可以任意縮放。文字永遠以「最終大小」重新向量繪製（`content_scale_factor`），
**不會**被點陣放大縮小而變糊。斷點以「邏輯寬度」（視窗寬度 ÷ UI 縮放）判斷，常數在 `UITheme.BP_*`：

| 模式 | 邏輯寬度 | 版面 |
|---|---|---|
| **寬** WIDE | ≥ 1280 | 三欄：工作階段清單 240／聊天（自動撐滿）／檢視面板 320 |
| **中** MEDIUM | 960 – 1279 | 三欄，但左欄 208、右欄 264 |
| **窄** NARROW | < 960 | 左欄縮成 72 寬，只剩頭像；右側「檢視面板」變成**抽屜**：標題列右側的「檢視 · Token xxx」按鈕開關，Esc 或點旁邊的暗處關閉 |

- 聊天欄在寬螢幕不會無限拉長：內容欄置中，泡泡最大寬度約 **60 個中文字**（`UITheme.BUBBLE_MAX_CHARS`）。
- 檔案檢視窗置中，寬度上限 840，高度依內容、不超過視窗。
- 最小視窗 480×520（`UITheme.MIN_WINDOW`）。

### UI 縮放（HiDPI / 4K）

- 自動：依螢幕 DPI（`DisplayServer.screen_get_dpi()`）算出縮放倍率（1.0–3.0，四捨五入到 0.25），
  沒縮放的 4K 螢幕（高度 ≥ 2000）至少 1.5 倍。
- 手動：**Ctrl + `+` / Ctrl + `-`** 調整，**Ctrl + 0** 還原（75%–200%）。
- 除錯時可設 `UITheme.scale_override`（>0 時強制使用）。

---

## 字級（集中在 `UITheme`）

不要在 `main.gd` 或場景裡寫死 `font_size`。用這幾個等級：

| 常數 | 大小 | 用途 |
|---|---|---|
| `FS_XS` | 12 | 說明、時間、區段標題、系統訊息 |
| `FS_S` | 13 | 次要文字、權限標籤、IRIS 思考 |
| `FS_M` | 15 | 內文（預設） |
| `FS_L` | 20 | 標題列名字、品牌 |
| `FS_XL` | 28 | 章節標題、Game Over |

節點用「Theme 類型變體」套用：`label.theme_type_variation = UITheme.V_CAPTION`
（`V_META`、`V_TITLE`、`V_HEADING`、`V_THINK`、`V_SYS`…，完整清單在 `ui_theme.gd` 的 `V_*` 常數）。
要新增一種樣式，在 `UITheme.build()` 加一行 `_label_var(...)` 即可。

---

## 如何更換字體

字體路徑只在 `ui_theme.gd` 最上面的這幾個常數：

```gdscript
const FONT_SANS_PATH := "res://assets/fonts/NotoSansTC-VF.ttf"   # 內文
const FONT_MONO_PATH := "res://assets/fonts/JetBrainsMono-VF.ttf" # IRIS／系統文字、時間、標籤
const SYSTEM_SANS := [...]   # 找不到上面的檔案時，改用這些系統字體（依序嘗試）
const SYSTEM_MONO := [...]
```

**更換步驟：**

1. 把新字體檔（`.ttf` / `.otf`）放進 `assets/fonts/`，**確認授權允許隨遊戲散布**（建議 OFL），並把授權檔一起放進去。
2. 把 `FONT_SANS_PATH`（或 `FONT_MONO_PATH`）改成新檔案的路徑。或直接用同名檔案覆蓋舊的。
3. 用 Godot 編輯器開一次專案（或執行 `Godot --headless --path . --import`），讓它重新匯入字體。
4. 重新執行遊戲確認。

注意：

- **一定要是支援繁體中文的字體**，否則中文會退回後面的備援字體（混用會很醜）。
- 變動字重（variable font）的粗體用 `WEIGHT_BOLD`（700）；靜態字體會忽略這個設定。
- 備援順序：指定字體 → （等寬字體才有）內建 Noto Sans TC → 系統字體。檔案不存在、或尚未匯入時會自動使用系統字體，遊戲不會壞。
- 目前內建：Noto Sans TC（可變字重，OFL，`assets/fonts/NotoSansTC-OFL.txt`）、JetBrains Mono（OFL，`assets/fonts/JetBrainsMono-OFL.txt`）。
- 大字（標題）直接用一般向量繪製即可，縮放時會以最終大小重新繪製，不需要 MSDF。

---

## 檔案結構

| 檔案 | 內容 |
|---|---|
| `scripts/ui/ui_theme.gd` | 色盤、字體、字級、斷點、Theme |
| `scripts/ui/main.gd` / `scenes/main.tscn` | 主畫面、版面切換、對話與檢視面板 |
| `scripts/ui/avatar.gd` | 圓形頭像（含 `ghost` 灰階＋閃爍） |
| `scripts/ui/file_doc.gd` | 檔案 front matter 與各類型的解析 |
| `scripts/ui/file_view.gd`、`calendar_view.gd` | 各檔案類型的畫面 |

---

## 測試

```
# 劇本流程（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/run_story.gd -- prologue
# 介面冒煙測試（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/ui_smoke.gd
# 檔案類型、標記、斷點（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/file_views_test.gd
# 截圖（會開視窗）：1920×1080、1280×720、1100×700、900×700、520×760 → tests/screenshots/
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot.gd
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot.gd -- scale=1.5   # 模擬 HiDPI
```

自動測試**無法**測到：實際用滑鼠拖曳選取文字、右鍵標記的手感、頭像閃爍的視覺感受、縮放視窗時的拖曳過程。請手動確認。
