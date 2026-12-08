# UI 說明：版面、字體、字級、推論板、訊息層次、動態與音效

介面的顏色、字體、字級、斷點**全部集中在 `scripts/ui/ui_theme.gd`**。
劇本相關的語法（時間、角色外觀、檔案類型）在 `docs/寫作指南.md`。

**快捷鍵一覽**

| 鍵 | 功能 |
|---|---|
| `Tab` | 開／關推論板（`Esc` 也可關閉） |
| `E` / 右鍵 | 把選取的文字標記為線索 |
| `F` | 快轉（打字、動畫都縮短） |
| `M` | 靜音／取消靜音（會記住） |
| `R` | 減少動態（會記住） |
| `Ctrl` + `+` `-` `0` | UI 縮放 |
| `Esc` | 關閉推論板／檔案／抽屜 |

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

## 推論板（Tab）

線索與推論不再是右側的開關清單，而是一張**證據板**：

- **線索卡片**：線索名稱 + **來源標籤**（誰說的／哪個檔案）+ **遊戲內時間**。來源在標記時自動記錄
  （訊息 → 說話者與該訊息的時間；檔案 → 檔名與標記當下的工作階段時間；劇本 `give_clue` → 目前工作階段的使用者）。
- **推論節點**：成立的推論是獨立的卡片（牛皮紙＋紅框＋紅色「推論」章），放在右側（板子太窄時放在線索下方），並以紅線連到它的每一條線索卡片。
- **連結的三種方式**（結果完全相同，都是「草稿」）：
  1. 把一張卡片**拖到另一張卡片上**放開；
  2. 從卡片右側的 **○**（鐵環）拉出一條紅線，放到另一張卡片上；
  3. **點選**卡片（或鍵盤 Tab 切換焦點後按 Enter／Space），依序選取的卡片會自動連成一串（無障礙的備用操作）。再點一次取消。
- 把卡片拖到空白處可以**自由擺放**（擺過的卡片不會再被自動排列移動）。
- 連好後按「**推論**」：規則、花費、「方向對了但還缺什麼」的提示**完全沿用** `GameState.try_hypothesis()`。
  成立 → 草稿清空、新推論節點出現並畫線；失敗 → 扣 `INFER_FAIL_COST`（10）、卡片紅閃＋抖動、提示 toast、錯誤音；
  選不到兩張 → 只提示、不扣。失敗後草稿保留，可以直接調整再試。
- 入口：右側檢視面板的「推論板（Tab）」按鈕、`Tab` 鍵；窄版（< 960）時標題列也有「推論板」按鈕（抽屜內同樣有）。
  開啟推論板會先關掉抽屜／檔案視窗。
- 檢視面板只保留精簡的**線索數量與名稱清單**（滑鼠移上去看說明）和推論清單。

程式：`scripts/ui/evidence_board.gd`（面板、草稿、排列）、`board_card.gd`（卡片基底：互動、紙張、拖曳）、
`board_canvas.gd`（軟木板、紅線、圖釘）、`scripts/ui/board/`（卡片種類、外觀）。
`main.gd` 的 `_run_infer(ids)` 負責呼叫規則並給回饋。卡片寬度、間距在 `evidence_board.gd` 最上面的常數。

### 外觀：證據板（紅線＋圖釘）

- **板面**：暗色軟木（程式產生的可拼接雜訊貼圖，無外部素材）＋上方一盞冷白檯燈的光暈＋四周暗角；
  卡片上方也有一層很淡的暗角，讓整張板子像在昏暗房間裡，但文字仍清楚。
- **卡片是紙**：每張卡片依 id 固定一個小角度（±1.4°）**只歪斜紙張**，文字不旋轉（保持銳利）；
  紙張有陰影、細紙紋，滑鼠移上去或選取時陰影變大（像被拿起）。頂端一顆圖釘（顏色依 id 固定）。
- **紅線**：連結是一條略微下垂的紅線（二次曲線＋陰影＋纖維高光），兩端各用一顆小紅圖釘釘在
  「面向對方的卡片邊緣內側」。紅線貼在軟木上、**從卡片底下穿過**，所以永遠不會蓋住卡片文字。
  草稿＝亮紅、較粗；已成立的推論連線＝暗紅、較細，並有畫出動畫。拉線時那條線拿在手上（在最上層），
  線頭是一顆跟著滑鼠的圖釘。
- **選取**＝青色外框（IRIS 的顏色：系統在標示你選的東西）；拖到卡片上準備放下＝紅框；推論失敗＝紙張變暗紅＋紅框＋抖動。
- 色盤、紙色、紅線顏色、歪斜角度、圖釘大小都在 `scripts/ui/board/board_style.gd`（`BoardStyle`），與全域 `UITheme` 分開。
  （`UITheme.V_BCARD*` 已不再使用。）

### 卡片種類（`kind`）

| kind | 類別 | 樣子 | 額外欄位 |
|---|---|---|---|
| `text`（預設） | `TextClueCard` | 索引卡：藍色打字章（來源）＋時間＋紅色表頭線＋橫線 | — |
| `image` | `ImageClueCard` | 拍立得：照片＋手寫說明（線索名稱）＋來源 · 時間；比文字卡高 | `image`：`Texture2D`／`Image`／`res://`、`user://` 路徑；`caption`（可省略，預設線索名稱） |
| `file` | `FileSnippetCard` | 連續報表紙：檔名章、線索名稱、幾行等寬字摘錄 | `snippet`（可省略，預設說明） |
| `hypothesis` | `HypothesisCard` | 牛皮紙＋紅框＋紅色「推論」章、結論、由幾條線索推得 | （推論節點專用） |

卡片資料（`BoardCards.clue_data(id)`）＝ `{id, kind, title, desc, who, when, …}`，`kind` 與額外欄位的來源（後者覆蓋前者）：

1. 線索定義 `GameState.defs.clues[id]` 的欄位（例如 `{"kind": "image", "image": "res://…"}`）。
   目前 `@clue` 語法只有三欄（`chat_script_parser.gd` 未解析 kind），劇本要用圖片線索時需在 parser 加一欄或選項。
2. 加入線索時的來源 `GameState.add_clue(id, {kind:…, who:…, when:…, card: {kind: "image", image: <Texture2D>, title: "…"}})`
   的 `card` 字典——給執行中產生的線索用（例如玩家在畫面上框選的區域、截圖）。

不認得的 `kind` 會退回 `text`（並印出警告）。測試用圖片：`tests/fixtures/board_photo.png`（程式產生，非外部素材）。

**新增一種卡片**（例如行事曆片段 `calendar`）：

1. 在 `scripts/ui/board/` 新增 `calendar_clue_card.gd`：`extends BoardCard`，實作
   `_build(d)`（用 `_ink_label()`／`_add_stamp()` 建內容；字型用 `UITheme.V_*` 字級 token，顏色用 `BoardStyle.INK*`），
   視需要覆寫 `card_height(w)`（較高的卡片，排列會自動以每列最高的卡片計算）、`_paper_color()`、`_draw_paper(r)`（紙上的裝飾，已套用歪斜）。
2. 在 `scripts/ui/board/board_cards.gd` 的 `KINDS` 加一行 `"calendar": preload(".../calendar_clue_card.gd")`。
3. 在 `tests/board_test.gd` 的「card kinds」段加一個測試。
互動（點選、拖曳、拉線、放下、失敗閃爍）都在基底 `BoardCard`，新種類不用處理。

---

## 訊息層次

| 發話者 | 外觀 |
|---|---|
| 人類 | **無襯線字體**、圓角**泡泡**；名字旁有時間戳；從左側滑入 |
| **IRIS 輸出** | **等寬字體**、**扁平主控台區塊**（無圓角泡泡，左側青色細線）；`>` 提示符號 + 逐字打出 + 游標 `▌`；時間戳；最後一則輸出的游標會持續閃爍直到下一則訊息 |
| IRIS 思考（`思考:`） | 較暗的等寬字、縮排、細線、`›` 開頭 —— 看起來是「內心獨白」，不是說出口的話 |
| 系統（`系統:`） | 置中、極小的灰色等寬字 |
| 選項按鈕 | 「IRIS 候選輸出」：等寬字、`>` 開頭、左側色條。**◆ 青色**＝推論／線索解鎖、**■ 黃色**＋（權限名）＝權限解鎖、結尾 `· 數字`＝Token 花費。（樣式：`UITheme.V_CANDIDATE`） |

**時間戳規則**：每則人類／IRIS 訊息顯示 `HH:MM`。劇本用 `do session(…, "3/15（一）09:12")` 與 `do time(…)` 設定「基準時間」；
兩者之間，工作階段有一個**虛擬時鐘**：每則人類訊息推進 3 秒 + 每字 0.3 秒（最多 20 秒），IRIS 訊息 4 秒 + 每字 0.15 秒（最多 12 秒）
（常數 `CLOCK_HUMAN`、`CLOCK_AI`，在 `main.gd`）。所以一段長對話會自然「過了幾分鐘」；標題列與左側清單的時間也跟著走。
`do time(…)` 一律把時鐘重設成劇本寫的時間，因此**劇本的時間永遠優先**，時鐘不會倒退到比劇本更早。思考與系統訊息沒有時間戳。

---

## 動態（Motion）

所有動畫時間都經過 `scripts/ui/motion.gd` 的 `Motion.t(秒數)`：

- **訊息**：人類泡泡滑入＋淡入；IRIS 區塊淡入後逐字打出（約 46 字／秒，最長 2.2 秒）並顯示游標；思考／系統淡入。
- **打字中**：底部「X 正在輸入…▌」游標閃爍。
- **工作階段開始**：標題卡，顯示日期時間（例：`3/16（二）02:13`）、名字、職稱，淡入 → 停留 → 淡出（約 2 秒）。
- **切換工作階段**：訊息區與頭像淡入。
- **覆蓋層**：檔案視窗、遊戲結束／章節結束、窄版抽屜、推論板淡入。
- **快轉 `F`**：所有動畫縮到 15%（`Motion.FAST_SCALE`）、IRIS 不逐字、不發打字音。
- **減少動態 `R`**：所有動畫與逐字顯示都改成瞬間完成、不顯示標題卡、游標不閃爍。設定存在 `user://settings.cfg`；
  預設值在 `Prefs.REDUCE_MOTION_DEFAULT`（`scripts/ui/prefs.gd`）。

（頭像的 ghost 閃爍屬於角色外觀，不受 `R` 影響。）

---

## 音效（Sfx）

全部**程式合成**，沒有任何下載或錄製的音檔：`scripts/autoload/sfx.gd`（autoload 名稱 `Sfx`）在啟動時用程式生成 `AudioStreamWAV`。

| 聲音 | 何時 | 做法 |
|---|---|---|
| 鍵盤聲 `tick` | 人類「正在輸入」、IRIS 逐字輸出 | 3 種短促的高通雜訊＋低頻悶響，音高隨機微調 |
| 通知 `notify` | 收到人類新訊息 | 兩個柔和的正弦音（五度），冷、空 |
| 點擊 `click` | 任何按鈕 | 極短的 12 ms 滴聲 |
| 錯誤 `error` | 標記失敗、推論失敗、遊戲結束 | 兩個下行的低音，略微失諧 |
| 線索 `clue` / 成功 `success` | 標記成功／推論成立、章節結束 | 上行五度／三音琶音 |
| 環境嗡鳴 `hum` | 一直循環 | 55 Hz 雙音（相差 0.5 Hz 的緩慢拍頻）＋八度，4 秒無縫迴圈，音量極低 |

- 音量集中在 `sfx.gd` 最上面：`MASTER_DB`（主音量）、`SFX_DB`、`AMBIENT_DB`。執行時會建立 `SFX`、`Ambient` 兩條 bus，送往 Master。
- **`M` 靜音**（Master bus 靜音，設定記在 `user://settings.cfg`）。
- 想換音色：改 `_build_streams()` 裡的參數（頻率、衰減、時長），或把 `assets/sfx/*.wav` 載入後取代 `_streams[...]`。
- 想在別處加音效：`Sfx.click()` / `Sfx.error()` / `Sfx.notify()` …（見 `sfx.gd` 的 public API）。

---

## 檔案結構

| 檔案 | 內容 |
|---|---|
| `scripts/ui/ui_theme.gd` | 色盤、字體、字級、斷點、Theme |
| `scripts/ui/main.gd` / `scenes/main.tscn` | 主畫面、版面切換、對話與檢視面板、時鐘、標題卡 |
| `scripts/ui/evidence_board.gd`、`board_card.gd`、`board_canvas.gd` | 推論板（面板、卡片基底與拖曳、軟木板／紅線／圖釘） |
| `scripts/ui/board/` | 推論板的卡片種類（`board_cards.gd` 對照表）與外觀（`board_style.gd`） |
| `scripts/ui/motion.gd`、`prefs.gd` | 動畫時間（快轉／減少動態）、玩家偏好（靜音、減少動態） |
| `scripts/autoload/sfx.gd` | 程式合成音效、bus、靜音 |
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
# 推論板（連結→推論成功／失敗、卡片種類、紅線圖釘位置）、訊息層次、時鐘、減少動態、音效合成（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/board_test.gd
# 推論板的真實滑鼠事件：點選、卡片拖到卡片、從 ○ 拉線、拖到空白處（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/board_drag_test.gd
# 截圖（會開視窗）：1920×1080、1280×720、1100×700、900×700、520×760 → tests/screenshots/
#   另含 board_*（推論板，1920／1280／900／520）、chat_lin_*（IRIS 主控台區塊、思考、時間戳）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot.gd
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot.gd -- scale=1.5   # 模擬 HiDPI
# 只截推論板（會開視窗、不跑劇本，較快）：文字／圖片／檔案卡、拉線中、推論失敗 → board_demo_*
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/board_screenshot.gd
```

自動測試**無法**測到（請手動確認）：

- 實際用滑鼠拖曳選取文字、右鍵標記的手感、頭像閃爍的視覺感受、縮放視窗時的拖曳過程。
- 推論板：拖曳時的手感與預覽、拖到板子邊緣、很多張卡片時的捲動、觸控螢幕。
- 推論板外觀：紅線下垂的程度、紅線從卡片底下穿過是否自然、紙張歪斜角度、暗角強度（在實際螢幕亮度下）；
  卡片很多、連線交錯時是否仍看得清楚；滑鼠移上去時陰影變化。
- **音效的聽感**（音量比例、鍵盤聲是否煩人、嗡鳴是否太明顯）、靜音是否真的無聲。
- **動畫的節奏**（逐字速度、標題卡停留時間、滑入距離）；截圖只能看靜止畫面。
- 4K／HiDPI 下推論板的版面。
