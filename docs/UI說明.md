# UI 說明：版面、字體、字級、推論板、訊息層次、動態與音效

介面的顏色、字體、字級、斷點**全部集中在 `scripts/ui/ui_theme.gd`**。
劇本相關的語法（時間、角色外觀、檔案類型）在 `docs/寫作指南.md`。

## 三套介面主題（F9）

**推薦預設：花漾服務台**（`bloom`）。這是重新立案的 **design**，取代被否決的企業明亮／霓虹夜班／紙本檔案；不再以「黑底換面板 hue」為方向。三案有不同大色塊、圓角、邊線與深度，不只更換強調色。完整提案與參考取捨見 `docs/game-ui/art-direction-proposals.md`。

按 **F9** 依序切換「花漾服務台 → 夜班遊樂場 → 橘印調查局」，不重開場景、不推進劇本、不扣 Token、不清除選項或推論板草稿／手動卡片位置；開著的檔案與 LYCORIS 支援面板也會即時換色。
選擇由 `Prefs.palette` 記在 **`user://settings.cfg` → `[ui] palette`**；沒有設定、無效或已退休的三個主題 id 都回到花漾服務台。

### 三案概念與色域

- **花漾服務台（推薦）**：維序醫療把助理包裝成彩色琺瑯玩具。薰衣草左欄＋薄荷右欄＋向日葵身份卡＋淡紫整條 IRIS 舞台，配奶油色閱讀面；圓角、實線與短硬陰影讓草稿像實體按鍵。紫／黃／綠承接 IRIS 卡通插畫，友善企業產品裡出現死者帳號時反而更不安。參考 Animal Crossing 的柔和但明確回饋、Persona 5 的一致圖形文法與角色化選單；不複製葉子、角色、拼貼、字體或原作配色。
- **夜班遊樂場**：大面積葡萄紫機殼、孔雀綠調查側板、紫羅蘭內心區與萊姆 IRIS，讓工作站有夜間遊戲機感；直角、平行刻線與細亮邊，無泛光。參考 Persona 5 的階層圖形及 Slay the Spire 的提交前費用清楚；不照搬原作構圖、卡框或特效。
- **橘印調查局**：象牙白閱讀面、杏橘左欄、芥末黃右欄、鮭魚身份卡、杏桃思考區，像公司發行的調查刊物。方角、雙底線、尺標、無按鍵投影，墨綠 IRIS 配深棕正文；不是舊版暗綠紙本。參考 Slay the Spire 的草稿／已提交分離與 Persona 5 的字級／圖形敘事；不把軟木材質搬到聊天、不複製牌面或專有素材。

| 角色／Token | 花漾服務台 | 夜班遊樂場 | 橘印調查局 |
|---|---|---|---|
| 閱讀底 `BG` | `#fff7e6` | `#241c38` | `#fff1d8` |
| 左欄 `SESSION_RAIL` | `#bca0e9` | `#4d286a` | `#edbb82` |
| 右欄 `INSPECTOR_RAIL` | `#a7ddc8` | `#1e484b` | `#f3d478` |
| 身份卡 `HEADER` | `#ffd266` | `#543b6c` | `#f2b69b` |
| IRIS 整區 `REASONING` | `#d1bcf6` | `#492783` | `#f6c58f` |
| 正文 `TEXT` | `#2e253d` | `#fff6e5` | `#352921` |
| IRIS 墨／標記 `ACCENT` | `#46267b` | `#d7ff85` | `#244f57` |
| 公司品牌 `BRAND` | `#712130` | `#ffbe9f` | `#813429` |
| 全員共用人類 `HUMAN_BUBBLE` | `#fffcf4` | `#533b50` | `#fff9eb` |
| IRIS 回覆 `AI_BUBBLE` | `#d9ede5` | `#21464a` | `#d5e4d4` |
| 調查／疑問 `INVESTIGATION` | `#154e46` | `#f7d37e` | `#225344` |
| LYCORIS 墨 `LYCORIS` | `#942341` | `#ffabc5` | `#8c2440` |
| LYCORIS 面板標題帶 `LYCORIS_BG` | `#ffd9dc` | `#582944` | `#f8cebd` |
| 焦點 `FOCUS` | `#a11d75` | `#f8bdff` | `#86245b` |
| 持續選取 `SELECTION` | `#2b5988` | `#9edfff` | `#275c89` |
| 成功 `SUCCESS` | `#205332` | `#a5e4b3` | `#2c5431` |
| 警告 `WARNING` | `#63460f` | `#ffe18d` | `#68430d` |
| 危險／失敗 `DANGER` | `#8c2436` | `#ffb8b4` | `#872832` |
| 停用 `DISABLED` | `#503d59` | `#c6b8d3` | `#574536` |

- 顏色佔據左右欄、身份卡與整條內心舞台，**不是只給幾條小線上色**。人類皆靠左共用一種泡泡；IRIS 靠右、等寬平面輸出；選項仍是草稿按鈕＋固定花費欄。
- IRIS、公司品牌、調查、焦點、選取、狀態各有語意角色；位置、形狀、標籤與價格共同辨識，不以顏色單獨傳意。
- LYCORIS **不再借用 IRIS 區**（不換頭像、不換舞台色）：它在右側滑出的**支援面板**裡回答，面板標題帶用 `LYCORIS_BG`、左緣與標題用 `LYCORIS` 紅，內文用一般 `PANEL`／`TEXT`。右欄標題列的「助手」鈕用 `LYCORIS` 底色（實心、方角），在冷色的檢視面板裡一眼就找得到。uneasy／alert 用 6% 心情色混入 IRIS 舞台，不新增 glitch。
- 原狀態點／形狀、軟木／紙卡／紅線、角色 PNG 完全不重染。正文、時間及來源 **≥4.5:1**、最小 **13px**；亮底 hover 會加深墨色，不能照舊一律變白。工具提示與回饋 popup 也有對應紙／漆面。

### 如何微調

1. 在 `scripts/ui/ui_theme.gd` 的 **ROLES** 找角色，例如 `"BRAND": "company_ink"`。
2. 在 **PRIMITIVES** 找三欄 hex：`bloom / nightshift / risograph`。同角色不同場景不要另寫 hex。
3. 在 **FINISHES** 設定圓角、泡泡、邊線與深度；`SurfaceFinish` 畫靜態圓珠／斜刻線／尺標，不能改動排版或輸入。
4. `ACCENT` 僅代表 IRIS，不是通用強調；`WARN` 為 `DANGER` 相容別名。`active_ink()` 處理亮／暗底 hover，不把亮底字漂白。
5. 跑 `tests/palette_test.gd`，再非 headless 跑 `tests/screenshot_palettes.gd`。查看 **`tests/screenshots/artdir/contact_sheet.png`**：左花漾／中夜班／右橘印，依列是聊天選項、推論板、含線索檢視面板、LYCORIS 支援面板、520×760 聊天；原尺寸與推薦方向的互動／抽屜／檔案／不安狀態 PNG 在同資料夾。

色彩層次：**primitive（原始色階）→ semantic（ROLES）→ component（Theme 樣式）**。固定美術顏料是另一種元件 token：`IrisPortrait` 的 `PETAL` 等及 `BoardStyle` 的紙／墨／紅線／軟木值不隨 UI 換色，也不能拿來當一般按鈕配色。

**快捷鍵一覽**

| 鍵 | 功能 |
|---|---|
| `Tab` | 開／關推論板（`Esc` 也可關閉） |
| `E` / 右鍵 | 把選取的文字標記為線索 |
| 右鍵（沒有選取文字時） | **擷取**滑鼠下的東西（熱區） |
| `C` | 進入／離開**擷取模式**：拖曳框選一塊畫面（右鍵、`Esc` 也會取消） |
| 點 IRIS 區 / `Space` / `Enter` | IRIS 思考：下一句（文字還在出現時，先把這句顯示完）。**拖曳選字不算** |
| `H` | 開／關 IRIS 思考紀錄（也可以點左下角 IRIS 區的頭像） |
| `Q` | 請 LYCORIS 看看這段對話（＝檢視面板右上角的「助手 · 20」）；面板開著時再按 `Q` 關閉 |
| 點支援面板 / `Space` / `Enter` | 支援面板開著時：LYCORIS 的下一句（最後一句之後＝關閉面板）；優先於 IRIS 思考 |
| `F` | 快轉（打字、動畫都縮短；IRIS 思考自動往下走） |
| `M` | 靜音／取消靜音（會記住） |
| `R` | 減少動態（會記住） |
| `F9` | 循環切換介面主題（會記住；不重開劇本） |
| `Ctrl` + `+` `-` `0` | UI 縮放 |
| `Esc` | 取消擷取模式／關閉思考紀錄／推論板／檔案／支援面板／抽屜 |

---

## 回饋提示（popup，取代原本底部的 toast）

扣 Token、標記／擷取失敗、新線索、推論結果、開檔案、選項花費、`F`／`M`／`R` 切換……都改成一個**小提示框**，
跳在**觸發它的地方旁邊**，約 1.5 秒後淡出。原本畫面底部那一行 toast（`%Toast`）已經拿掉。
程式：`scripts/ui/feedback_popups.gd`（`FeedbackPopups`：外觀、位置規則、堆疊、淡出），`main.gd` 的 `_toast()`／`_toast_at()` 決定錨點。

- **滑鼠觸發**（點按鈕、右鍵標記、點檔案列、按推論…）：出現在**滑鼠旁**。如果滑鼠在按鈕上，提示放在那個按鈕的**上方**（沒空間就下方、右邊、左邊），
  **絕對不蓋住剛點的那個按鈕**。（「剛點」＝最近一次輸入是滑鼠，而且在 `POINTER_FRESH_MS` 0.8 秒內。）
- **鍵盤觸發**：出現在**相關的元素旁**：`E` 標記 → 選取的那段文字旁；`F`／`M`／`R` → 左欄的快捷鍵說明旁（窄版收起時在標題列下方）；提示 agent 的「-20 Token」→ 支援面板標題帶的左邊（滑鼠或 `Q` 都一樣，面板那一欄整條都避開）；其他 → 聊天標題列下方。
- **擷取**：出現在擷取的範圍旁（右鍵＝滑鼠旁，框選＝框旁）。
- **縮放視窗時**：舊的錨點／避讓範圍會失效，因此收起存活中的短 popup；不把舊座標留到窄版造成越界。
- **永遠不蓋住選項**（聊天欄底部的 IRIS 候選輸出）：選項顯示中時，選項清單整塊都算「要避開」的範圍，提示會往上跳到對話紀錄上。
- **選項的花費**：選了要花 Token 的選項時，跳出「-N Token」（在剛點的選項上方）。
- **好幾個同時出現**：後出現的往上（或往下）疊，不會互相重疊；全部限制在畫面內（離邊 `MARGIN` 6px）。
- 顏色：扣分／失敗＝`DANGER`（舊名 `WARN`），新線索／疑問＝琥珀 `INVESTIGATION`，推論成立／擷取成功＝綠 `SUCCESS`，一般花費與訊息＝`TEXT`；文字仍會寫明結果與花費。

| 常數（`FeedbackPopups`） | 值 | 說明 |
|---|---|---|
| `LIFE` | 1.5 秒 | 停留時間（含淡出）；減少動態 `R` 時一樣停 1.5 秒，只是沒有動畫 |
| `FADE_IN` / `FADE_OUT` | 0.12 / 0.35 秒 | 淡入／淡出（經過 `Motion.t()`，快轉時縮短） |
| `RISE` | 8px | 出現時往上飄的距離 |
| `GAP` | 8px | 和錨點、和其他提示之間的距離 |
| `MAX_W` | 340px | 最寬；太長會換行 |

---

## 響應式版面（像網頁一樣重新排版）

視窗可以任意縮放。文字永遠以「最終大小」重新向量繪製（`content_scale_factor`），
**不會**被點陣放大縮小而變糊。斷點以「邏輯寬度」（視窗寬度 ÷ UI 縮放）判斷，常數在 `UITheme.BP_*`：

| 模式 | 邏輯寬度 | 版面 |
|---|---|---|
| **寬** WIDE | ≥ 1280 | 三欄：工作階段清單 240／聊天（自動撐滿）／檢視面板 320 |
| **中** MEDIUM | 960 – 1279 | 三欄，但左欄 208、右欄 264 |
| **窄** NARROW | < 960 | 左欄縮成 72 寬，只剩頭像；右側「檢視面板」變成**抽屜**：標題列下方那一列的「檢視 · Token xxx」按鈕開關，Esc 或點旁邊的暗處關閉。同一列最右邊還有「助手 · 20」（和「推論板」「檢視」並排） |

- **IRIS 區**：三種模式都一樣，畫面最下方一整條（見「IRIS 區」）。三欄（含窄版抽屜）都只到 IRIS 區的上緣為止。
- 標題列：名字與職稱同一行（職稱太長時以「…」截斷），下一行是權限標籤，讓對話紀錄多一些空間。
  窄版時，「推論板／檢視 · Token／助手 · 20」三顆按鈕在標題列**自己的一列**（`%ToggleRow`，靠右），不擠在時間／狀態那一欄（窄版標題列因此高 14px）。
- 聊天欄底部的「正在輸入…」那一行在**選項出現時隱藏**（兩者不會同時出現），把高度讓給對話紀錄。
  1280×720 出選項時，對話紀錄約可同時看到 5 則一行的訊息泡泡（測試會檢查 ≥ 5）。
- 聊天欄在寬螢幕不會無限拉長：內容欄置中，泡泡最大寬度約 **60 個中文字**（`UITheme.BUBBLE_MAX_CHARS`）。
- 檔案檢視窗置中，寬度上限 840，高度依內容、不超過視窗。
- 最小視窗 480×520（`UITheme.MIN_WINDOW`）。

### Logo（左上角）

- **標誌**（`scripts/ui/brand_mark.gd`，`BrandMark`）：六片光圈葉片圍著一個小圓點（iris＝虹膜＝相機光圈，也呼應 IRIS 的花瓣頭）。
  **程式畫的向量圖**，任何大小、任何 UI 縮放都清楚；IRIS 的 `ACCENT`（預設紫墨），葉片有兩階色。葉片之間的縫在小尺寸也至少 1.6px。
- **字標**（`scripts/ui/brand_logo.gd`，`BrandLogo`＝`%Brand`）：「**IRIS**」（粗、字距加寬、IRIS 語意色）＋同色小徽章「**v2**」；
  寬版下面多一行品牌色小字「維序醫療 內部助理」（`UI_BRAND_SUB`）。中版沒有這行。
- **窄版**（左欄 72px）：**只有標誌**，置中；滑鼠移上去顯示「IRIS v2　維序醫療 內部助理」。
- 標誌大小：寬 30／中 28／窄 34px（`BrandLogo.MARK_SIZE`）。
- **換成正式的 logo**：放 `assets/brand/logo.svg`（或 `logo.png`，建議正方形、透明背景）就會取代程式畫的標誌，字標不變。
- **App／視窗圖示**：`assets/brand/icon.svg`（深色圓角方塊＋同一個標誌），`project.godot` 的 `application/config/icon`。
  由 `tools/make_brand_icon.gd` 用同一份幾何產生（改了 `BrandMark` 之後重跑一次）。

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
| `FS_XS` | 13 | 說明、時間、系統訊息、數量徽章、快捷鍵提示（**最小字級，任何地方都不要再小**，包括行事曆時間軸） |
| `FS_S` | 14 | 次要文字、權限標籤、檢視面板的區段標題、工具按鈕、思考紀錄 |
| `FS_M` | 16 | 內文（預設）：聊天、檢視面板的線索／推論／檔案名稱 |
| `FS_L` | 20 | 標題列名字、品牌、Token 數字 |
| `FS_XL` | 28 | 章節標題、Game Over |
| `THOUGHT_FS` | 寬 18／中 17／窄 16 | IRIS 區的思考（約內文 +2）；閒置台詞再小 `IDLE_FS_DROP`（2） |

（2026-12 調整：原本 12／13／15／20／28、思考 21／19／15。內文太小、思考太大，改成內文 16、思考只比內文大 2。）

**最小 13px、玩家要比對的小字要亮**（2026-12 UI 審查 12）：行事曆時間軸原本是 `FS_XS - 2`（11px），改成 `FS_XS`。
玩家要拿來比對的時間與來源（訊息時間戳、左側清單的時間、行事曆的時間軸與事件時間、信件欄位名稱、思考紀錄的時間）
用 `UITheme.V_STAMP`（等寬 13px、顏色 `UITheme.STAMP`，隨主題改變、比 `TEXT_DIM` 亮、對比至少 4.5：1）；
推論板卡片上的時間用 `BoardStyle.INK_SOFT`（#383c43，紙上對比約 6.5：1）。`tests/polish_test.gd` 會掃過整個畫面確認沒有小於 13px 的字。

**敘事標題**（2026-12 UI 審查 05，不換字體）：章名、目前的疑問、推論結論用**字重＋字距**做成標題感：
`UITheme.narrative(字重, 字距)` 是同一套 Noto Sans TC 加粗、加字距（`FontVariation.spacing_glyph`）。

| 樣式 | 用在 |
|---|---|
| `V_NARRATIVE_XL`（28px、800、字距 6） | 章節結束／Game Over 的標題 |
| `V_NARRATIVE`（20px、800、字距 2） | 推論板的「目前的疑問」、工作階段開始的標題卡（名字） |
| `narrative(800, 1)` / `narrative(600, 1)` | 推論卡片的結論、檢視面板的推論名稱與目前的疑問 |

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
  成立 → 草稿清空、新推論節點出現並畫線，**新的結論和它的來源卡片進入聚焦**（見下方「推論成立後的聚焦」）；失敗 → 扣 `INFER_FAIL_COST`（10）、卡片紅閃＋抖動、在「推論」按鈕旁跳出回饋（見「回饋提示」）、錯誤音；
  選不到兩張 → 只提示、不扣。失敗後草稿保留，可以直接調整再試。
- 入口：右側檢視面板工具列的「推論板 Tab」、`Tab` 鍵；窄版（< 960）時標題列也有「推論板」按鈕（抽屜內同樣有）。
  開啟推論板會先關掉抽屜／檔案視窗。
- 檢視面板只保留精簡的**線索數量與名稱清單**（滑鼠移上去看說明）和推論清單。

### 目前的疑問（2026-12 UI 審查 09）

推論板標題下方有一條「**目前的疑問**」：開著的疑問用敘事標題（`V_NARRATIVE`）顯示，例如「這個帳號為什麼仍能登入？」；
**解開的疑問留下紀錄**（一行暗色小字「✓ 問句　— 解答」），然後才是下一題。沒有任何疑問時整條不顯示。
檢視面板的工具列下方也有一行精簡的「目前的疑問」（最新開啟的那一題；滑鼠移上去看全部）。
疑問開啟／解開時跳出回饋「新的疑問：…」／「疑問解開：…」（琥珀調查色，在檢視面板那一行旁）。

- 劇本語法 `@question id | 問句 | 開啟條件 | 解答條件 | 解答`（見 `docs/寫作指南.md`「目前的疑問」）。
- 規則：`scripts/story/questions.gd`（`Questions.update()`），狀態在 `GameState.questions`（`open`／`solved`，只會往前走，不會再關上）。
  `main.gd` 在 `GameState.changed`、狀態（presence）改變、工作階段開始時重新判斷。
- **不能洩漏答案**：問句只問「看到的事」，開啟條件要等玩家看到那件事之後才成立。

### 推論成立後的聚焦（2026-12 UI 審查 10）

推論成立時，新的結論卡片和它的來源卡片**聚焦** `EvidenceBoard.FOCUS_TIME`（2.4 秒，快轉縮短）：
它們有暖色的檯燈光暈與外框（`BoardStyle.FOCUS`），其他卡片變暗（`BoardStyle.FOCUS_DIM`），軟木上那一塊多一圈燈光，板子自動捲到結論；
之後自己恢復。`EvidenceBoard.focus_on(ids)`／`end_focus()`。

**由推論解鎖**：某個選項的條件含有 `has("推論id")`，而且那個推論已經成立時，這個選項**第一次**出現時上方有一行
「**由推論解鎖：<推論名稱>**」（琥珀調查色小字，在按鈕裡面）。之後再出現就不標示。只標推論（線索、檔案解鎖的不標）。

### 卡片的重量感（2026-12 UI 審查 07，只在推論板）

- **拿起**：按住卡片時紙張微微放大（`BoardStyle.LIFT_SCALE` 3.5%）、陰影變長變遠；放開時帶一點回彈落回原位。
- **吸附**：拖著卡片經過另一張卡片時，那張卡片會「迎上來」（稍微抬起＋紅框）；放上去時它被壓一下（`thunk()`）再回來，並響一聲 `pin`。
- **放下**：拖到空白處放開，卡片從抬起的高度落下、輕微回彈（`settle()`），響一聲 `card_drop`。
- 文字永遠不旋轉；減少動態 `R` 時都直接到位（沒有動畫）。

程式：`scripts/ui/evidence_board.gd`（面板、草稿、排列）、`board_card.gd`（卡片基底：互動、紙張、拖曳）、
`board_canvas.gd`（軟木板、紅線、圖釘）、`scripts/ui/board/`（卡片種類、外觀）。
`main.gd` 的 `_run_infer(ids)` 負責呼叫規則並給回饋。卡片寬度、間距在 `evidence_board.gd` 最上面的常數。

### 外觀：證據板（紅線＋圖釘）

- **板面**：暗色軟木（程式產生的可拼接雜訊貼圖，無外部素材）＋上方一盞冷白檯燈的光暈＋四周暗角；
  （2026-12 UI 審查 04：軟木的顆粒對比降低、拿掉亮點，紙卡的橫線與紙紋更淡；紙邊、陰影、圖釘、紅線不變）
  卡片上方也有一層很淡的暗角，讓整張板子像在昏暗房間裡，但文字仍清楚。
- **卡片是紙**：每張卡片依 id 固定一個小角度（±1.4°）**只歪斜紙張**，文字不旋轉（保持銳利）；
  紙張有陰影、細紙紋，滑鼠移上去或選取時陰影變大（像被拿起）。頂端一顆圖釘（顏色依 id 固定）。
- **紅線**：連結是一條略微下垂的紅線（二次曲線＋陰影＋纖維高光），兩端各用一顆小紅圖釘釘在
  「面向對方的卡片邊緣內側」。紅線貼在軟木上、**從卡片底下穿過**，所以永遠不會蓋住卡片文字。
  草稿＝亮紅、較粗；已成立的推論連線＝暗紅、較細，並有畫出動畫。拉線時那條線拿在手上（在最上層），
  線頭是一顆跟著滑鼠的圖釘。
- **選取**＝`SELECTION` 藍色家族外框；鍵盤焦點＝`FOCUS` 紫色家族虛線（不等於已選取）；拖到卡片上準備放下＝材質紅線框；推論失敗＝紙張變暗紅＋`DANGER` 框＋抖動。
- 紙色、紅線、軟木、歪斜角度、圖釘大小在 `scripts/ui/board/board_style.gd`（`BoardStyle`）；選取／失敗框讀取全域 `UITheme`，推論板外框與標題讀取調查角色。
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
   劇本用 `@clue` 的第 4 欄設定（`kind=image, image=res://…`，見 `docs/寫作指南.md`「線索卡片的種類」）。
2. 加入線索時的來源 `GameState.add_clue(id, {kind:…, who:…, when:…, card: {kind: "image", image: <Texture2D>, title: "…"}})`
   的 `card` 字典——給執行中產生的線索用：**擷取**到的線索用這個放截圖（`{kind: "image", image: <ImageTexture>}`，見「擷取」）。

不認得的 `kind` 會退回 `text`（並印出警告）。測試用圖片：`tests/fixtures/board_photo.png`（程式產生，非外部素材）。

**新增一種卡片**（例如行事曆片段 `calendar`）：

1. 在 `scripts/ui/board/` 新增 `calendar_clue_card.gd`：`extends BoardCard`，實作
   `_build(d)`（用 `_ink_label()`／`_add_stamp()` 建內容；字型用 `UITheme.V_*` 字級 token，顏色用 `BoardStyle.INK*`），
   視需要覆寫 `card_height(w)`（較高的卡片，排列會自動以每列最高的卡片計算）、`_paper_color()`、`_draw_paper(r)`（紙上的裝飾，已套用歪斜）。
2. 在 `scripts/ui/board/board_cards.gd` 的 `KINDS` 加一行 `"calendar": preload(".../calendar_clue_card.gd")`。
3. 在 `tests/board_test.gd` 的「card kinds」段加一個測試。
4. 要讓劇本的 `@clue … | kind=calendar` 能用：在 `chat_script_parser.gd` 的 `CLUE_KINDS` 加上名字。
互動（點選、拖曳、拉線、放下、失敗閃爍）都在基底 `BoardCard`，新種類不用處理。

---

## 檢視面板（右側；窄版是抽屜）

由上到下分成幾段，段與段之間留 18px。**資料列不加框**；線索／推論／檔案的區段表頭共用一條內嵌底帶與下緣細線（2026-12 面板分離 pass），搭配字級、字重與數量徽章辨識。整體檢視面板有獨立明暗與結構邊線；只有能點的資料列才有 hover。
程式：`scenes/main.tscn` 的 `Inspector` 節點（結構）、`main.gd` 的 `_refresh_inspector()`（內容）、
`scripts/ui/inspector_rows.gd`（`InspectorRows`：各種列的樣子）、`tool_tile.gd`（`ToolTile`：工具按鈕）、
`glyph.gd`（`Glyph`：程式畫的小圖示，不依賴字型或素材）。樣式都在 `UITheme`（`V_INSP_HEAD`、`V_BADGE`、`V_TOOL`、`V_FILE_ROW`…）。

| 段落 | 樣子 |
|---|---|
| **Token** | 左邊「Token」標題，右邊大號成功色等寬數字（`FS_L`）＋暗色「/ 起始值」，下面一條細進度條 |
| **工具列** | 三個小方塊按鈕：**標記 E**、**擷取 C**、**推論板 Tab**（LYCORIS 的「助手」鈕不在這一列，在檢視面板右上角，見「提示 agent（LYCORIS）」）。左上是線條圖示、右上是快捷鍵、下面是短名稱；滑鼠移上去看完整說明（「標記選取文字 (E / 右鍵)」…）。有邊框＋hover，一看就是「工具」，和下面的資料不同 |
| **線索** ⟨數量⟩ | 標題＋調查色數量徽章＋一條細線。每條線索＝琥珀小方塊＋名稱（內文字級），**沒有框、不能點**；滑鼠移上去看說明與來源（「— 林以真　3/15（一）09:12」） |
| **目前的疑問** | 只有在有開著的疑問時出現（工具列下方）：調查色小標「目前的疑問」＋最新一題（敘事字重）。見「推論板 → 目前的疑問」 |
| **推論** ⟨數量⟩ | 每條推論＝調查色 `◆`＋紙色名稱（敘事字重），左側琥珀直線、內嵌暗底（結論，和線索明顯不同） |
| **檔案** ⟨數量⟩ | 可點的檔案列：類型圖示（行事曆／信件／表格／文件，依檔案的 `type:`）＋檔名＋下一行小字「權限：行事曆」；右側對齊：未開啟＝`· 15`（開啟花費）、已開啟＝`✓`（再開免費）。平常是平的，hover 才出現底色與左側品牌色線 |

- 空的段落只顯示暗色小字「（無）」（`V_EMPTY`），數量徽章為 0 時也變暗。
- 內容超過高度時整個面板捲動；捲軸細、暗，出現時內容自動往左讓出位置。
- 寬（320）、中（264）、窄版抽屜（最寬 320）都用同一套排版；工具列在所有寬度都是**一列三個**（`%Tools` 是 `HBoxContainer`）。檢視面板最上面的「檢視」那一列（`%HeadRow`）右端是「助手 · 20」鈕（`HelpButton`）：整個在面板內側，距右緣 8px 以上，不壓框線。

---

## 訊息層次

| 發話者 | 外觀 |
|---|---|
| 人類 | **無襯線字體**、圓角**泡泡**，**寬度跟著內容**（最寬到欄寬）；從左側滑入 |
| **IRIS 輸出** | **等寬字體**、**扁平主控台區塊**（無圓角泡泡，左側 IRIS 色線），寬度跟著內容、**靠右對齊**（像一般通訊軟體的「自己發的訊息」；人類訊息靠左，名字＋時間也靠右）；`>` 提示符號 + 逐字打出 + 游標 `▌`；最後一則輸出的游標會持續閃爍直到下一則訊息 |
| IRIS 思考（`思考:`） | **不寫進對話紀錄**，而是出現在畫面底部的 **IRIS 區**（見下一節）—— 內心獨白，對話對象看不到 |
| 系統（`系統:`） | 置中、極小的灰色等寬字 |
| 選項按鈕 | 「**尚未送出的決定**」（不是已送出的 IRIS 輸出）：見下方「選項」 |

**訊息分組**（2026-12 UI 審查 01）：同一個人**連續**的訊息合成一組（`main.gd` 的 `_group()`：對話紀錄裡的 `Group` VBox），
名字＋時間只在組的最上面出現一次，組內泡泡間距較小（`GROUP_SEP` 4px）；組內後面的訊息如果**分鐘數變了**，時間會小小地顯示在泡泡右側
（時間戳是線索，不能丟）。中間有別人說話、系統訊息，就開新的一組。思考不進對話紀錄，所以不會打斷分組。
泡泡寬度＝文字寬度＋內距（`_fit_bubble()`），最寬到欄寬；視窗改變大小時重新計算。

### 選項（2026-12 UI 審查 02）

選項做成**還沒送出的決定**，和已經送出的 IRIS 輸出（等寬字＋左側青線的主控台區塊）明顯不同：
`scripts/ui/choice_button.gd`（`ChoiceButton`），樣式 `UITheme.V_CANDIDATE`。

- **按鈕**：無襯線字、四邊細框、圓角、稍微浮起（淡陰影）；滑鼠移上去：底色變亮、框用 `SELECTION`；按下：壓平、深底；焦點用獨立 `FOCUS` 環；整個按鈕都是點擊範圍。
- **花費**固定在右側一欄（`UITheme.CHOICE_COST_W` 84px）：「**11 Token**」（等寬字，`V_CHOICE_COST`）；免費的選項這一欄空白；Token 不足：按鈕停用、花費變紅。
- 標記形狀照舊：**◆ 調查紙色**＝推論／線索解鎖、**■ 警告金色**＋（權限名）＝權限解鎖；條件是隱藏數值（信任…）的不標示。**不標示哪個是「對的」選擇**。
- 推論解鎖的選項第一次出現時，按鈕上方一行「由推論解鎖：<推論名稱>」（見「推論板 → 推論成立後的聚焦」）。
- 選項上方的小標「IRIS 候選輸出 · 尚未送出」（`V_CHOICE_HEAD`）。

### 色域與材質層次（亮／暗三方向）

亮底不再硬套「閱讀區一定最暗」；以下是推薦預設花漾服務台。夜班使用暗閱讀桌，橘印使用無按鍵投影的印刷層；功能階層相同、表面文法不同。

| 表面 | Token／底色 | 結構 |
|---|---|---|
| 聊天紀錄 | `SURFACE` #fff7e6 | 安靜奶油閱讀桌，深墨正文 |
| 工作階段左欄 | `SESSION_RAIL` #bca0e9 | 薰衣草機殼、6px 分隔縫；選中的工作階段是淡黃按鍵＋固定左側標記 |
| 檢視右欄／窄版抽屜 | `INSPECTOR_RAIL` #a7ddc8 | 整塊薄荷調查側板，表頭底帶＋資料列不額外套框 |
| 聊天身份卡 | `HEADER` #ffd266 | 向日葵黃漆面、品牌墨粗上緣、短投影，不增加高度 |
| IRIS 區 | `REASONING` #d1bcf6 | 淡紫舞台、原六角形繞框線；只屬於 IRIS（LYCORIS 不再換這一區） |
| LYCORIS 支援面板 | `PANEL` #f3eaff＋標題帶 `LYCORIS_BG` #ffd9dc | 蓋在右欄上；左緣 3px `LYCORIS` 紅線＋往左的短陰影，像從右邊滑出的工具窗 |
| 選項托盤 | `TRAY` #e2d2f4 | 嵌入機殼、較厚上緣；僅有選項時顯示 |
| 尚未送出的選項 | `RAISED` #fffcf4 | 奶油琺瑯鍵、2px 墨邊、短硬投影；hover 淡黃＋藍框，按下壓平 |

不新增發光或 audit/token glitch；狀態點、頭像 PNG 與推論板實體材質不變。選項消失時托盤跟著消失（`main.gd` 的 `_sync_tray()`）。
焦點用獨立洋紅環，和選中工作階段的固定藍色左側標記不同。

**IRIS 輸出與捲軸間距修正**：紀錄右側固定保留 `SCROLL_LANE`（12px），泡泡寬度以「分配到的聊天欄寬度」扣除捲軸寬度計算，
不再用泡泡自己撐大的最小寬度反推可用空間。重新排版會在容器更新最小尺寸後重試（有次數上限），即使 1920 → 1280 仍在同一斷點也能縮回；
避免 IRIS 區塊碰到捲軸，以及整個聊天欄被撐到檢視面板底下。回歸測試：`tests/surface_separation_test.gd`。
視覺方向鎖、表面／輸入清單與 QA：`docs/game-ui/`；重截：`tests/screenshot_surfaces.gd -- phase=after`；灰階模糊：`python -I tools/ui_surface_diagnostics.py tests/screenshots/surface_after`。

**時間戳規則**：每則人類／IRIS 訊息顯示 `HH:MM`。劇本用 `do session(…, "3/15（一）09:12")` 與 `do time(…)` 設定「基準時間」；
兩者之間，工作階段有一個**虛擬時鐘**：每則人類訊息推進 3 秒 + 每字 0.3 秒（最多 20 秒），IRIS 訊息 4 秒 + 每字 0.15 秒（最多 12 秒）
（常數 `CLOCK_HUMAN`、`CLOCK_AI`，在 `main.gd`）。所以一段長對話會自然「過了幾分鐘」；標題列與左側清單的時間也跟著走。
`do time(…)` 一律把時鐘重設成劇本寫的時間，因此**劇本的時間永遠優先**，時鐘不會倒退到比劇本更早。思考與系統訊息沒有時間戳。

---

## IRIS 區（畫面底部）

劇本的 `思考:` 行不會出現在對話裡，而是出現在畫面最下方的 **IRIS 區**：遊戲對話框風格的一整條，左下角是六角形框的 **IRIS 頭像**。
IRIS 區**只放 IRIS 的內心話**；選項（候選輸出）照舊在聊天欄、最新訊息的下方。
程式：`scripts/ui/thought_box.gd`（`ThoughtBox`）、`iris_portrait.gd`（`IrisPortrait`）、`iris_idle.gd`（`IrisIdle`）；
三欄怎麼讓位由 `main.gd` 的 `_layout_iris_zone()` 決定。常數都在 `thought_box.gd` 最上面。

### 版面

| 常數 | 值 | 說明 |
|---|---|---|
| `ZONE_RATIO` | 0.175 | 寬／中版：IRIS 區高度＝視窗高度 × 0.175（原本 0.25） |
| `ZONE_RATIO_NARROW` | 0.15 | 窄版（< 960）（原本 0.2） |
| `ZONE_MIN_H` / `ZONE_MAX_H` | 76 / 200 | 高度上下限（原本 80／300） |
| `PORTRAIT_RATIO` | 1.3 | 頭像高度＝IRIS 區高度 × 1.3，上面約 23% 會**凸出** IRIS 區（原本 1.5） |
| `PORTRAIT_MAX_W` | 0.3 | 頭像最寬佔視窗寬度的 30%（窄版會因此縮小；IRIS 區跟著變矮，維持比例）（原本 0.34） |
| `PORTRAIT_MIN_H` | 104 | 頭像最小高度（原本 120） |
| `FRAME_GAP` | 6 | 頭像框和 IRIS 區邊線之間的間距 |
| `TEXT_PAD_Y` / `TEXT_PAD_Y_NARROW` | 16 / 11 | IRIS 區上緣 → 名牌、最後一行 → 視窗底的留白 |
| `PLATE_GAP` / `PLATE_GAP_NARROW` | 10 / 7 | 名牌 → 思考文字的間距 |

實際大小（縮放 100%）：1920×1080 → IRIS 區 189、頭像 246；1280×720 → 126／164；1100×700 → 122／159；900×700 → 105／137；520×760 → 114／148。
（原本 1920×1080 是 270／405、1280×720 是 180／270，太佔空間。）

- IRIS 區橫跨**整個視窗寬度**；左欄、聊天、檢視面板（窄版抽屜）都只到它的上緣。
- 頭像是**尖頂六角形**的框（寬：高＝0.866：1），貼在左下角；**角色會從框裡「探出來」**（見「頭像」：圖片不裁成六角形）。IRIS 區的上邊線不是直線：從左邊沿著頭像框的左上、右上斜邊**繞過頭像**，
  再沿右側直邊下來，接著一路直線到右邊（右上角切一個小斜角）。邊線是心情色的細線＋很淡的光暈，下面有一條更淡的細線與幾個刻度。
- 凸出的部分不會蓋到東西：左欄內容（工作階段清單、快捷鍵提示）在頭像上方結束（左欄底部保留一塊 `ThoughtSpacer`）；
  聊天欄如果延伸到頭像上方（目前只有窄版；寬／中版的頭像在左欄範圍內），**最下面那一列**（「正在輸入…」與選項）會往右縮到頭像右側，
  而且至少和凸出部分一樣高，所以對話紀錄一定在頭像上方結束（選項靠下對齊，貼著 IRIS 區）。
- 擷取模式的提示在頭像頂端上方。回饋提示（扣 Token、新線索…）跳在觸發的地方旁邊，見「回饋提示」。

### 思考

- 右側是文字區：上面一個**名牌**（「IRIS · 內部推理」，左側色條，心情色）＋右邊「紀錄 H · 數量」按鈕；下面是思考文字。
  IRIS 區上緣到名牌、名牌到文字、文字到視窗底都留白（`TEXT_PAD_Y`、`PLATE_GAP`），文字不會貼著邊線。
- 字比內文稍大，像遊戲對話：`UITheme.THOUGHT_FS`（寬 18／中 17／窄 16），無襯線字，每行前面一個心情色的 `›`。
  1280×720 約放得下 2 行、1920×1080 約 4 行；放不下的舊行只在紀錄裡。
- **一次只顯示一句（AVG 風格）**：每一行 `思考:` 取代上一行（`MAX_LINES`＝1；之前的都在紀錄 `H` 裡）。
- **逐字出現**：每秒 `THOUGHT_CPS`（45）字。出現的過程中頭像是「思考中」（花瓣慢慢轉）。快轉（`F`）、減少動態（`R`）時直接顯示。
- **點一下才往下走**：這句出現完之後，右下角出現閃爍的 **`▼`**（`MORE_MARK`，每 `MORE_BLINK` 0.5 秒亮暗一次；減少動態時不閃），
  **劇本停在這裡**，等玩家：點 IRIS 區（文字上或 IRIS 區的空白處都可以）、按 `Space` 或 `Enter`。
  文字還在出現時，第一下先把這句顯示完，第二下才往下走。
  - 點的判定：按下和放開的位置相差不超過 `CLICK_SLOP`（6px），而且**沒有選取文字**。拖曳選字（要標記線索）永遠不會往下走；
    選好之後照常按 `E`／右鍵標記，然後再點一下往下走。
  - `Space`／`Enter` 在 GUI 之前處理（不會按到有焦點的按鈕）；推論板、擷取模式、結束畫面打開時不處理（推論板用 Enter 選卡片）。
  - **快轉 `F`**：這句顯示後 `FAST_ADVANCE`（0.6 秒 × 文字速度）自己往下走。減少動態 `R` 不會自動往下走（它只管動畫）。
- 連續的幾行 `思考:`（中間沒有別人的訊息）算**同一串**：一串的開頭有淡入＋頭像外框一圈脈衝＋`think` 音效（快轉時不播），同一串後面的句子只換字。
- 最後一句思考會留著，直到：下一句思考、開新的工作階段，或**對話已經往下走**（之後有別的訊息）且過了 `THOUGHT_HOLD`（18 秒，快轉減半）。
  滑鼠停在文字上、正在看紀錄時不會計時。之後換成閒置台詞。
- **可標記**：思考文字可以選取，按 `E`／右鍵標記，規則和訊息一樣（`[clue=…]` 才算、沒有線索扣 5）。來源標籤：「IRIS（思考）」。

### 思考屬於工作階段（看別的工作階段時）

每一句思考都記得它是在哪個工作階段出現的（`ThoughtBox.entries[].key`＝工作階段的編號，`main.gd` 在每個工作階段開始時設定 `live_key`）。
IRIS 區永遠顯示**目前在看的那個工作階段**：

| 在看的工作階段 | IRIS 區 |
|---|---|
| 進行中的（live） | 照常：目前這句思考（▼ 等玩家點）或閒置台詞 |
| 別的、**還沒結束** | 那個工作階段的最後一句思考（可以標記） |
| 別的、**已結束**，且劇本有寫符合條件的 `@review` | **回顧**：名牌「IRIS · 回顧」，回顧的句子一次一句（有下一句時 ▼，點一下看下一句）。IRIS 頭像正常 |
| 別的、**已結束**，沒有回顧 | **待機中**：頭像睡著（`sleep`：花瓣下垂、閉眼、一個小「z」）＋變暗（`STANDBY_DIM`），邊線／名牌變灰（`STANDBY_COLOR`），名牌「IRIS · 待機中」；文字「（待機中）」，下面一行暗暗的「最後的思考 HH:MM」＋那個工作階段的最後一句思考（可以標記；沒有思考就只有「（待機中）」） |

- **閒置台詞只在進行中的工作階段出現**（看別的工作階段時不換台詞、不顯示）。
- 看別的工作階段時，進行中的工作階段如果出現新的思考：IRIS 區**不會**跳過去，名牌那一列右邊出現「● 進行中的工作階段有新的思考 · 點一下返回」，
  劇本照樣停著等；點 IRIS 區／`Space`／`Enter` 會回到進行中的工作階段，再點一下才往下走（快轉 `F` 時照常自動往下走）。
- 回顧的語法見 `docs/寫作指南.md`「回顧（`@review`）」。`main.gd` 的 `review_lines(entry)` 在每次切換過去時判斷條件。

### 閒置台詞

- 沒有正在顯示的思考時（開場、思考結束後、新的工作階段），文字區顯示一句**閒置台詞**，例如「（運作中……）」。
  每 `IDLE_MIN`–`IDLE_MAX`（20–40）秒換一句，不會連續同一句；字比思考小、顏色比較暗（`UITheme.V_IDLE`）。
- 台詞放在 `story/zh_TW/iris_idle.txt`，格式見 `docs/寫作指南.md`「IRIS 閒置台詞」（可以限定章節、心情，指定頭像表情）。
- 緊張的場面：劇本寫 `do iris_quiet(true)`，閒置時只顯示「……」（`QUIET_TEXT`），`do iris_quiet(false)` 恢復。思考照常顯示。
  序章：陳立的工作階段整段 quiet。

### 頭像（IrisPortrait）

- 吉祥物：**花朵頭的人形**，頭是一朵鳶尾花，花瓣像相機光圈圍著中間的一隻眼睛（3 片淺紫的後瓣＋3 片深紫、帶黃色條紋的前瓣）；
  莖當脖子，藍色西裝、白襯衫、葉子形狀的領帶、掛著識別證。
- 保留既有 PNG 插畫；沒有對應圖時才用**程式畫的佔位圖**：粗黑描邊、平塗色＋**一個**陰影色（賽璐璐）。本次不更換頭像。
- 表情（`IrisPortrait.STATES`）：

| 狀態 | 什麼時候 | 樣子 |
|---|---|---|
| `neutral` | 預設（心情 calm／cold） | 花瓣張開，偶爾眨眼 |
| `thinking` | 思考文字出現的過程中（心情是 calm／cold 時） | 花瓣慢慢旋轉，眼睛往右上看 |
| `happy` | 閒置台詞標了 `[face=happy]` | 花瓣張大、眼睛笑成 ∩、腮紅 |
| `uneasy` | `do iris_mood("uneasy")` | 花瓣半閉、眼皮蓋住上半、瞳孔縮小往旁邊看 |
| `glitch` | `do iris_mood("alert")` | 整張圖分成幾條橫帶左右錯開、彩色雜訊條、眼睛打叉 |
| `sleep` | 看已結束、沒有回顧的工作階段（待機中） | 花瓣下垂、閉眼、旁邊一個小「z」；整張圖變暗（靜態）。目前沒有 `sleep.png` 時用 `neutral.png`＋變暗 |

  `thought_box.face_override = "happy"` 可以強制指定（給之後的劇本／提示 agent 用，`""` 還原）。減少動態時不轉、不眨眼、雜訊不跳動。
- **換成正式的圖**：把 PNG 放到 `assets/iris/<狀態>.png`（`neutral.png`、`thinking.png`、`happy.png`、`uneasy.png`、`glitch.png`、`sleep.png`），
  有圖就用圖、沒有就用程式畫的；某個狀態沒有圖時先用 `neutral.png`。
  **不裁成六角形（2026-12，boss 決定）**：圖片（**透明背景**）畫成六角形的 `ART_SCALE`（1.16）倍大、底部比六角形低 `ART_DROP`（5%）；
  六角形高度 `ART_CUT`（75%，下方斜邊開始的地方）**以下**照舊裁在框裡（身體），**以上不裁**、而且畫在框線**上面**——花瓣、花蕊會蓋過框線、探出框外。
  探出的範圍限制在 `IrisPortrait.overflow_rect()`（框的上方、左右各多 3%），`ThoughtBox.geometry()` 的 `art`／`art_top`／`art_right`
  會把這塊算進版面：左欄、聊天欄底部那一列（選項、正在輸入）、擷取提示、思考紀錄都在它上方或右側結束，不會被蓋到（`thought_box_test` 五種視窗大小都會檢查）。
  **沒有透明背景的圖**（完全不透明）會照舊裁成六角形。現有的圖用 `python -I tools/key_portrait_bg.py <png…>` 去掉深色背景
  （從邊緣灌水填色＋離眼睛遠的大塊封閉背景；瞳孔和背景同色，所以眼睛附近的不動）。`IrisPortrait.pop_art = false` 可以改回全部裁切。
  建議尺寸 **866×1000**（六角形的比例 0.866：1）、透明背景；臉放在離上緣約 40% 的地方。
  `glitch.png` 存在時，上面仍會疊彩色雜訊條。
- 點頭像＝開／關思考紀錄。

### 心情、紀錄、換說話者

- **心情（mood）**：`do iris_mood("calm" | "cold" | "uneasy" | "alert")` 改變 IRIS 區邊線、頭像框、名牌的顏色（青／冷灰／琥珀／紅）＋頭像表情。
  顏色在 `ThoughtBox.MOODS`、表情在 `ThoughtBox.MOOD_FACE`；名稱清單在 `ChatRunner.IRIS_MOODS`（兩邊要一致）。
- **思考紀錄**：點 IRIS 頭像、「紀錄 H」或按 **`H`**。列出這次遊玩的**所有**思考，依工作階段分組（`— 名字　時間`），每行前面是當時的 `HH:MM`。
  紀錄面板出現在頭像上方。點外面、`Esc`、「關閉」關掉；開推論板／檔案／結束畫面時會自動關閉。紀錄裡的文字也可以標記。
- **換成另一個 AI**：IRIS 區只有**一個頭像位置**。
  先用 `thought_box.add_speaker("v1", {name, head, color, shape, image, art, sound})` 登記外觀，
  再用 `thought_box.set_speaker("v1")` 把**同一個頭像**換成那個 AI 的樣子（`shape`：`hex`／`diamond` 幾何圖形、`lycoris`（舊的提示 agent 佔位圖，現在沒有用到），
  或 `image` 放一張圖、`art` 指定一個放 `<表情>.png` 的資料夾，和 IRIS 一樣從框裡探出來），
  IRIS 區邊線、頭像框、名牌顏色與文字也一起換；`set_speaker("iris")` 換回 IRIS。
  `add_thought(…, by = "v1")` 會自動切換（換人時一定開新的一串）；開始新的工作階段（`clear_bubble()`）會自動換回 IRIS。
  紀錄裡其他 AI 的行前面會有名字標籤。這是保留的通用 API：劇本語法沒有開放，提示 agent **也不用它**。
- **IRIS 區只放 IRIS 自己的內心思考**（2026-12-10 起）。原本給提示 agent 用的「插話」（`interject()`、IRIS 區的「提示」按鈕、LYCORIS 頭像／紅色舞台）已經拿掉；
  LYCORIS 改在右側的**支援面板**回答（見下一節），它的話也不再寫進 IRIS 的思考紀錄。

### 提示 agent（LYCORIS）

請另一個 AI（單純的輔助 agent）看看**正在看的這段對話**。規格見 `docs/機制構想.md`「提示 agent」與「LYCORIS 改為右側滑出的輔助工具面板」；
劇本語法 `@hint` 與「沒有新建議」台詞檔見 `docs/寫作指南.md`「提示（`@hint`）」。
程式：`scripts/ui/hint_agent.gd`（`HintAgent`：選哪一個提示 `pick()`、台詞池 `pick_line()`）、
`scripts/ui/support_panel.gd`（`SupportPanel`：右側滑出的支援面板）、`scripts/ui/lycoris_mark.gd`（`LycorisMark`：彼岸花 logo）、
`main.gd` 的「hint agent」段（`hint_phase()`、`hint_state()`、`request_hint()`、`toggle_support()`、`_layout_support()`）、`GameState.log_hint()`。

- **按鈕**：「**助手 · 20**」（`HelpButton`，`UITheme.V_HELP`）：小、方角（圓角 ≤ 3px）、`LYCORIS` 實心底＋彼岸花 logo（左）＋文字「助手」＋價錢（`GameState.HINT_COST`），快捷鍵 **`Q`**。
  位置：寬／中版在檢視面板最上面「檢視」那一列的**最右端**；hover 變亮並換白框、按下變深、停用（面板開著／章節結束）時變成空心淡框＋淡字、焦點用 `FOCUS` 環。**沒有**「有新提示」的發光或脈動。
  支援面板開著時蓋住整個右欄，也蓋住這顆鈕——此時它本來就是停用的，關閉用面板標題的「×」（或 `Esc`／`Q`）即可。
  **窄版（< 960）**：檢視面板是抽屜，所以標題列下方那一列的**最右端**也有同款的「**助手 · 20**」（在「推論板」「檢視 · Token」之後）。
  滑鼠移上去：「請 LYCORIS 看看這段對話（Q）。有新的建議時 -20 Token；沒有新的、或重看說過的建議，不收費。」
  `Q` 和按鈕一樣；面板開著時再按 `Q` 是關閉。開推論板／檔案時按 `Q`，面板會開在它們下面（關掉就看得到）。
- **支援面板**（`SupportPanel`）：按下去，一個像 IDE 側邊助理的工具面板**從畫面右緣滑出**，**剛好蓋住右欄（檢視面板）**，同寬同高；
  IRIS 區、聊天欄、選項都不會被蓋到。關掉（滑回右邊）就看到原本的檢視面板。
  - **標題帶**（`LYCORIS_BG`，底線 `LYCORIS` 紅）：小的彼岸花 logo（22px，**不是頭像**）＋「**LYCORIS · 支援助理**」（重看時「… 重述」）＋小字「這段對話：林以真　09:12」＋右邊的「**×**」（`Esc` 也可以關）。
  - **內文**：LYCORIS 的話，一句一句出現（逐字，45 字／秒；快轉、減少動態時直接出現）；前面說過的句子留在上面、改用次要墨色。
    句子出現完後右下角 **▼** 閃爍；點內文、`Space`、`Enter`：先把這句顯示完 → 下一句 → 最後一句之後**關閉面板**。拖曳選字不算點。
    內文的字和 IRIS 思考一樣可以選取、按 `E` 標記。底部小字提示下一下會做什麼（「點一下／Space：下一句」或「…：關閉」）。
  - `Space`／`Enter` 在面板開著時**先給面板**；IRIS 區如果有一句等著被點，它會繼續等，面板關掉後再點 IRIS 區。
  - **窄版**：沿用抽屜的位置（右邊、最寬 320），從畫面右緣滑出；但**停在選項上方**（有選項時，面板的底邊在選項列上方 8px），選項一直看得到、點得到。
    打開抽屜（「檢視」）會關掉支援面板，按「支援」會先關掉抽屜；面板開著時窄版不能擷取（和抽屜一樣，下面的東西被蓋住了）。
  - 顏色全部用主題的語意色（`PANEL`、`TEXT`、`TEXT_DIM`、`LYCORIS`、`LYCORIS_BG`），`F9` 換主題時開著的面板也會即時換色、不重播。
  - **換 logo**：放一個 `assets/brand/lycoris_logo.svg`（或 `.png`）就會取代程式畫的彼岸花（`LycorisMark.make()`）。
    程式畫的版本：側面的彼岸花，花蕊像噴泉一樣往上往外彎、尖端有小點，下面幾片往回捲的花瓣和短莖；小於 30px 時自動減少筆畫（5 根花蕊、2 片花瓣），16–22px 也不會糊成一團。
  - `assets/agents/lycoris/*.png`（舊的 LYCORIS 頭像）留在專案裡，但目前沒有用到。
- **永遠可以按**，只有兩個例外（灰色）：支援面板開著（LYCORIS 正在回答）、章節結束畫面（章節結束時面板會自動關掉）。看過去（已結束）的工作階段時也可以按。
- **一次一則、一個價錢**（沒有分層）。按下去 LYCORIS 一定會出現，說的是：
  1. **新的建議**（這段對話有、還沒買過）：-20 Token（面板標題帶的**左邊**跳出「-20 Token」，不蓋到面板和選項），1–3 句；
  2. **說過的建議**（這段對話的建議都買過了，但還用得上；最後買的那則）：先一句「剛才說過了，再說一次。」之類，再重述，**免費**；面板標題「LYCORIS · 支援助理　重述」；
  3. **沒有新的**：一句「目前沒有要補充的。」之類，**免費、不扣 Token**（不會連續兩次同一句）。
     對話還在進行（訊息還沒說完）時是「對方還在說。我習慣等人說完，再下判斷。」之類；已結束的工作階段是「這段對話已經結束了…」之類；
  4. Token 不夠買新的建議：「有一則建議，要 20 Token。你的餘額不夠。我不賒帳。」之類，免費。
- **跟著對話，不跟著整體進度**：只看**正在看的那個工作階段**的提示（`@hint` 第 2 欄）；切到別的工作階段，按下去得到的是那段對話的提示。
- **不會講到還沒看到的東西**：訊息還在出現（打字中、逐字顯示）時不給提示；有錨點（`seen("ref")`）的提示在那則訊息**顯示之後**才有，
  可以在 IRIS 思考等點擊時問；沒有錨點的提示只在**出現選項**或**工作階段結束**之後才有。
- **演出**：只在支援面板裡（見上面）。**IRIS 區完全不變**：不換頭像、不換紅色、不寫進 IRIS 的思考紀錄（`H`）。
  LYCORIS 說過什麼記在 `GameState.hint_log`；要再看一次，就再按一次（說過的建議重看免費）。
- **紀錄**：**每一次按**都記在 `GameState.hint_log`：`kind`（`new` 付費／`replay` 重看／`none` 沒有新的／`tokens` 不夠）、id、花費、
  `free`（免費的那幾種＝true）、工作階段（角色 id＋第幾次）、時間、剩餘 Token。`hints_bought[id]`＝買過的提示。
  劇本條件可以用 `hint_bought("id")`、`hints_used()`（付費的次數；之後的劇情可以用，例如提示用太多的人會被 LYCORIS 記住）。
- **個性**：序章＝單純的輔助 agent：簡短、有禮、就事論事（1～2 行，可以用幾個字說理由）。**不帶 v1 暗示**（沒有「以前」、陳立的感情、3/5 時間戳）；身分線索延到後面章節，由 boss 決定。提示內容永遠正確。

---

## 擷取（右鍵／C 框選）

「選文字標記」之外的第二種取得線索的方式，用來拿**非文字**的線索（狀態燈、頭像、行事曆的格子…）。
劇本用 `@hotspot` 設定熱區（語法、錨點清單、花費見 `docs/寫作指南.md`）。

程式：`scripts/ui/capture_rules.gd`（`CaptureRules`：常數、花費、「完整包住」的判斷、錨點語法）、
`scripts/ui/hotspots.gd`（`Hotspots`：錨點 → 畫面上的矩形）、`scripts/ui/capture_layer.gd`（`CaptureLayer`：擷取模式的遮罩、框、花費預覽、快門閃光），
`main.gd` 的「capture (擷取)」段落（`capture_at()`、`capture_rect()`、截圖）。

- **右鍵**：
  - 滑鼠下有**選取中的文字** → 和以前一樣標記文字（規則不變）。
  - 否則，滑鼠下有**有效的熱區** → 擷取（免費）。
  - 否則，滑鼠下是「可擷取的元素」（標題列的頭像／名字／狀態／時間、左側清單的頭像、任何訊息泡泡、檔案內容、行事曆的格子與事件、表格格子、信件欄位）→ 擷取失敗，扣 5。
  - 點在空白背景、按鈕、捲軸上 → 什麼都不會發生。
- **擷取模式（`C`，或檢視面板工具列的「擷取 C」）**：畫面變暗、游標變十字，底部出現說明條（框到底部時說明條會跳到上方）。
  **按住左鍵拖曳**畫一個框，框外變暗、框角有對焦框，框的右下角即時顯示**花費與面積**（例：`3 Token · 2.6%`）。
  框超過畫面 25% 時框變**紅色**、顯示「太大：36% ＞ 25%」，放開也不會擷取（不扣分）。
  放開 → 扣面積花費，框裡**完整包住**任何有效熱區的元素就成功，否則再扣 5。擷取一次後自動離開模式。
  拖不到 8px 算點一下（仍在模式中）。**右鍵、`Esc`、再按 `C`** 取消。
  為什麼不用 Shift＋拖曳：Shift 在文字上是延伸選取，會和選文字衝突；用模式切換最清楚。
- **成功**：快門閃光（全畫面淡白閃一下＋擷取範圍變白、四角對焦框往內收）、音效 `capture`＋`clue`、提示「擷取：線索名稱（-N Token）」。
  推論板上會出現一張**照片卡**，照片就是擷取範圍的**截圖**（右鍵擷取＝元素四周多 10px；框選＝框的範圍；截圖時不會拍到遮罩與框）。
  線索如果自己有 `image=` 或 `kind=file`，就用線索自己的卡片。
- **失敗**：紅色閃一下、錯誤音、提示「框裡沒有可疑的東西（-N Token）」。
- **可以擷取的範圍**：推論板、思考紀錄、窄版抽屜、標題卡、結束畫面打開時都不能擷取；檔案視窗打開時只能擷取檔案內容；元素被捲出畫面也不算。
- 減少動態 `R`：沒有閃光（其他照常）；快轉 `F`：閃光縮短。

---

## 動態（Motion）

所有動畫時間都經過 `scripts/ui/motion.gd` 的 `Motion.t(秒數)`：

- **訊息**：人類泡泡滑入＋淡入；IRIS 區塊淡入後像 AI 串流輸出一樣**快速分塊顯示**（每個畫面數個字、速度略有起伏），
  整則回覆約 0.3–0.8 秒（字數 ÷ 110 字／秒，限制在 0.3–0.8 秒；常數 `IRIS_CPS`、`IRIS_STREAM_MIN/MAX` 在 `main.gd`）並顯示游標；思考／系統淡入。
- **打字中**：底部「X 正在輸入…▌」游標閃爍。
- **工作階段開始**：標題卡，顯示日期時間（例：`3/16（二）02:13`）、名字、職稱，淡入 → 停留 → 淡出（約 2 秒）。
- **切換工作階段**：訊息區與頭像淡入。
- **覆蓋層**：檔案視窗、遊戲結束／章節結束、窄版抽屜、推論板淡入。
- **快轉 `F`**：所有動畫縮到 15%（`Motion.FAST_SCALE`）、IRIS 回覆直接顯示、不發打字音。
- **減少動態 `R`**：所有動畫與串流顯示都改成瞬間完成、不顯示標題卡、游標不閃爍。設定存在 `user://settings.cfg`；
  預設值在 `Prefs.REDUCE_MOTION_DEFAULT`（`scripts/ui/prefs.gd`）。


---

## 音效（Sfx）

預設全部**程式合成**（柔和的正弦／鈴聲、低通濾波、平滑起音，沒有刺耳的方波或雜訊）：`scripts/autoload/sfx.gd`（autoload 名稱 `Sfx`）。
**每一個音效都有名字，而且都可以用真實音檔取代**（見下）。

### 音效清單與檔名

| 名字（檔名） | 何時播放 | 預設合成 |
|---|---|---|
| `notify` | **人類**傳來一則訊息：**每則一次**（不是每個字） | 兩個柔和鈴聲上行（G5→D6），約 0.4 秒，類似簡訊提示音 |
| `iris_reply` | **IRIS** 回覆：**每則一次**，回覆開始串流時播放（快轉 `F`／減少動態 `R` 時不播） | 約 0.4 秒、8 下輕柔的鍵盤敲擊，節奏不規則、逐漸收尾 |
| `click` | 任何按鈕；推論板點選第一張卡片 | **最輕的一層**：22 毫秒、很輕的圓潤滴聲（-15 dB） |
| `card_drop` | 推論板：卡片拖到空白處放下 | 短而乾：低沉的紙張落在軟木上的「咚」＋一點低通雜訊，約 0.08 秒，不帶餘音 |
| `pin` | 推論板：一條紅線釘上（拖到卡片上、從 ○ 拉線、依序點選第二張以後） | 短而乾：兩下很小的「喀」（圖釘壓進去），約 0.05 秒 |
| `error` | 標記失敗、推論失敗、遊戲結束 | 兩個下行的低音（低通，圓潤） |
| `clue` | 標記線索成功 | 兩個上行鈴聲（C5→G5） |
| `success` | 推論成立、章節結束 | **完整的一層**：C–E–G–C 上行琶音，落在持續的和弦上，再加兩下柔和的回音，約 1.3 秒 |
| `think` | IRIS 區出現一串新的思考（快轉時不播；同一串思考只響一次） | 一個很輕、偏高的玻璃音（G6），慢起音、微微下滑，約 0.4 秒 |
| `capture` | 擷取成功（和 `clue` 一起） | 柔和的相機快門：兩下低通的「喀」聲（開／關），約 0.16 秒 |
| `hum` | 一直循環的環境嗡鳴 | 55 Hz 雙音緩慢拍頻，4 秒無縫迴圈，音量極低 |
| `tick0` `tick1` `tick2` | （遊戲不直接播放）單一鍵盤敲擊，只是合成 `iris_reply` 的材料 | 輕柔的低通雜訊＋圓潤低頻 |

人類「正在輸入…」的過程**沒有聲音**；IRIS 回覆也沒有逐字的「答答答」。

**分層**（2026-12 UI 審查 08）：點擊幾乎聽不到；推論板的操作（放下卡片、釘紅線）短而乾；只有**推論成立**才給完整、有餘音的聲音。

**密度限制**：同一個音效在最短間隔內（`sfx.gd` 的 `MIN_GAP`：`notify` 0.45 秒、`iris_reply` 0.5 秒、`click` 0.06 秒、`card_drop` 0.08 秒、`pin` 0.06 秒、
`error`／`clue` 0.4 秒、`success` 0.5 秒、`think` 1.5 秒、`capture` 0.25 秒）再次觸發會被忽略，所以不會出現快速重複的聲音。

### 換成真實音檔

把檔案放進 **`assets/sfx/`**，檔名就是上表的名字，副檔名 `.wav`、`.ogg` 或 `.mp3`（同名時依序找 wav → ogg → mp3）：

```
assets/sfx/notify.wav       人類訊息音
assets/sfx/iris_reply.ogg   IRIS 回覆的打字聲（一段完整的短音檔，不要是單一按鍵）
assets/sfx/hum.ogg          環境嗡鳴（會自動設為循環）
```

- 有檔案就用檔案，**沒有就用合成**，所以可以只換其中幾個。不用改任何程式。
- 用 Godot 編輯器開一次專案（或執行 `Godot --headless --path . --import`）讓它匯入；若尚未匯入，遊戲也會在執行時直接讀取檔案。
- 請確認音檔授權允許隨遊戲散布。建議每個音效 0.2–0.8 秒（`hum` 除外）。檔案的音量太大或太小時，用 `VOLUME_DB` 微調。
- 音量：`sfx.gd` 最上面的 `MASTER_DB`、`SFX_DB`、`AMBIENT_DB`，以及各音效個別的 `VOLUME_DB`。執行時會建立 `SFX`、`Ambient` 兩條 bus，送往 Master。
- **`M` 靜音**（Master bus 靜音，設定記在 `user://settings.cfg`）。
- 想在別處加音效：`Sfx.click()` / `Sfx.notify()` / `Sfx.iris_reply()` …（見 `sfx.gd` 的 public API）。新增名字：在 `_build_streams()` 加一個合成（或先放一個檔案也要有合成備援）與 `MIN_GAP`。

---

## 狀態（Presence）與頭像

每個角色有類似 Discord 的狀態：**線上**（綠點）、**閒置**（黃點）、**請勿打擾**（紅點）、**離線**（灰點），外加一行自訂狀態文字。

- 狀態點畫在頭像右下角：左側工作階段清單（寬版與窄版）每個頭像、標題列的頭像都有。點的形狀也不同（紅點有橫槓、灰點是空心、黃點有缺口），不只靠顏色。
- 標題列名字下方的文字就是狀態文字，顏色跟著狀態（`presence_text_color()` 的高對比角色，狀態點原色不變）；沒有自訂文字時顯示預設：`● 線上` `● 閒置` `● 請勿打擾` `● 離線`（工作階段結束且離線時顯示「工作階段已結束」）。滑鼠移到清單項目上也看得到。
- 顏色：`UITheme.PRESENCE_ONLINE / IDLE / DND / OFFLINE`；文字：`localization/ui.csv` 的 `UI_STATUS_*`。
- 劇本怎麼控制（`@character presence=…`、`do presence(…)`）見 `docs/寫作指南.md`。狀態存在 `GameState.presence`，改變時發出 `presence_changed`。

### 頭像／標題列閃爍（已修正的 bug，2026-12 第二次）

**第一次（左側清單）**：`Avatar` 為了 ghost（陳立）效果寫了 `_process`（透明度脈動＋隨機「故障」閃爍＋橫向抖動）；
Godot 只要腳本定義了 `_process`，節點進入場景樹時就自動開啟處理，`setup()` 裡的 `set_process(false)` 被覆蓋，
結果**每一個**頭像都在閃。當時的修正是只讓標題列的 ghost 頭像閃。

**第二次（標題列，boss 回報「陳立的頭像和標題列還在閃」）**：原因就是那個**故意做的 ghost 閃爍**本身——
① 標題列的 ghost 頭像每個畫面 `queue_redraw()`＋改 `self_modulate`（透明度 0.76–0.88 脈動，每 1.8–5 秒一次 0.25–0.6 的「故障」），
② `main.gd` 的 `_process` 每個畫面隨機讓標題列的**狀態文字**（0.2–0.6）與**時間**（0.5–0.9）變透明。
實測（舊版程式）：看著陳立的工作階段 90 個畫面，標題列重畫 87 次、透明度一直在變；**沒有**重新排版（不是版面在跳）。
另外切換工作階段時頭像會從透明淡入 0.3 秒，看起來也像閃一下。

**修正**：效果整個拿掉。`Avatar` 沒有 `_process`，永遠是靜態的（ghost＝灰階＋虛線外框，沒有動畫）；
`main.gd` 的 `_process` 只剩游標閃爍（「正在輸入…▌」與最後一則 IRIS 輸出的 `▌`，而且只在亮／暗切換時更新那一個標籤）；
切換工作階段時只有對話紀錄淡入，標題列不做動畫；權限小標籤只在權限改變時才重建。
`tests/presence_test.gd` 會看著陳立的標題列 90 個畫面：重畫 0 次、重新排版 0 次、透明度不變、沒有節點在跑 `_process`。

---

## 檔案結構

| 檔案 | 內容 |
|---|---|
| `scripts/ui/ui_theme.gd` | 色盤、字體、字級、斷點、Theme |
| `scripts/ui/main.gd` / `scenes/main.tscn` | 主畫面、版面切換、對話與檢視面板、時鐘、標題卡 |
| `scripts/ui/evidence_board.gd`、`board_card.gd`、`board_canvas.gd` | 推論板（面板、卡片基底與拖曳、軟木板／紅線／圖釘） |
| `scripts/ui/board/` | 推論板的卡片種類（`board_cards.gd` 對照表）與外觀（`board_style.gd`） |
| `scripts/ui/motion.gd`、`prefs.gd` | 動畫時間（快轉／減少動態）、玩家偏好（靜音、減少動態、主題） |
| `scripts/autoload/sfx.gd`、`assets/sfx/` | 音效（程式合成，可用 `assets/sfx/<名字>.wav|ogg` 取代）、bus、靜音 |
| `scripts/ui/avatar.gd` | 圓形頭像（`ghost` 灰階虛線、狀態點；完全靜態） |
| `scripts/ui/inspector_rows.gd`、`tool_tile.gd`、`glyph.gd` | 檢視面板：線索／推論／檔案列、工具按鈕、程式畫的小圖示 |
| `scripts/ui/thought_box.gd`、`iris_portrait.gd`、`iris_idle.gd` | IRIS 區（版面、思考、閒置台詞、紀錄、心情、換說話者）、六角形頭像（程式畫的吉祥物／圖片）、閒置台詞檔 |
| `scripts/ui/capture_rules.gd`、`hotspots.gd`、`capture_layer.gd` | 擷取：常數與規則、熱區錨點的解析、擷取模式的畫面 |
| `scripts/ui/file_doc.gd` | 檔案 front matter 與各類型的解析 |
| `scripts/ui/file_view.gd`、`calendar_view.gd` | 各檔案類型的畫面 |
| `scripts/ui/choice_button.gd` | 選項按鈕（尚未送出的決定：外框、花費欄「N Token」、由推論解鎖的標示） |
| `scripts/story/questions.gd` | 目前的疑問（`@question`）：何時開啟／解開（狀態在 `GameState.questions`） |
| `scripts/ui/brand_mark.gd`、`brand_logo.gd`、`tools/make_brand_icon.gd` | 左上角 logo（向量光圈標誌＋字標）、App 圖示產生器（→ `assets/brand/icon.svg`） |
| `scripts/ui/hint_agent.gd`、`story/zh_TW/lycoris_lines.txt` | 提示 agent LYCORIS：選提示、「沒有新建議」台詞池 |
| `scripts/ui/support_panel.gd`、`lycoris_mark.gd` | LYCORIS 的支援面板（右側滑出、蓋住檢視面板）、彼岸花 logo（向量；可用 `assets/brand/lycoris_logo.svg/png` 取代） |
| `tools/key_portrait_bg.py` | 頭像圖去背（透明背景，讓角色可以探出六角形框） |

---

## 測試

新增色盤回歸：`Godot --headless --path . -s res://tests/palette_test.gd`。逐一解析全部語意 token、檢查三主題正文／資料對比與狀態分離、驗證即時換色不改 Token／選項／卡位／草稿／開著的 LYCORIS 支援面板，並實際送 F9、檢查設定後還原玩家偏好。
視覺重截：`Godot --path . -s res://tests/screenshot_palettes.gd`（不能 headless）；三方向 × 六個主要狀態，加推薦方向的真實 hover／held press／focus／disabled／popup／檔案／不安／窄板子／02:13 等，31 張原尺寸 PNG＋一張三欄聯絡表在 `tests/screenshots/artdir/`，截圖與 logs 依專案既有規則不進 Git。

```
# 劇本流程（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/run_story.gd -- prologue
# 介面冒煙測試（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/ui_smoke.gd
# 檔案類型、標記、斷點（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/file_views_test.gd
# 2026-12 UI 審查：訊息分組／泡泡寬度（01）、選項＝尚未送出的決定＋花費欄（02）、明暗層次＋選項托盤（03）、敘事標題（05）、
#   卡片重量感（07）、音效分層（08）、目前的疑問 @question（09）、推論聚焦＋由推論解鎖（10）、最小 13px＋時間對比（12）、頭像探出框（P）（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/polish_test.gd
# 2026-12 UI 審查截圖（會開視窗）：1920×1080／1280×720／900×700／520×760 各有 polish_chat（選項＋分組＋IRIS 探出框）、
#   polish_lycoris（提示 agent 的支援面板）、polish_unlock（由推論解鎖）、polish_board（目前的疑問＋聚焦）、polish_calendar（時間軸 13px）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_polish.gd
# 推論板（連結→推論成功／失敗、卡片種類、紅線圖釘位置）、訊息層次、時鐘、減少動態、音效合成（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/board_test.gd
# 推論板的真實滑鼠事件：點選、卡片拖到卡片、從 ○ 拉線、拖到空白處（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/board_drag_test.gd
# 檢視面板：Token、工具列（標記／擷取／推論板，三格）＋右上角「助手」鈕、線索／推論／檔案列的種類與數量徽章、空狀態、寬／中／窄版抽屜都放得下（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/inspector_test.gd
# IRIS 區：思考不進對話紀錄、一次一句、逐字出現、點擊／Space／Enter 才往下走（▼、拖曳選字不算、E 標記不會往下走、推論板開著時 Enter 不算、F 自動往下走）、紀錄（H／頭像）、可標記、5 種視窗大小的版面（選項／對話／左欄／抽屜／擷取提示都不碰到 IRIS 區與凸出的頭像；文字留白；1280×720 對話紀錄放得下 ≥ 5 則泡泡）、
#   閒置台詞與 iris_quiet、iris_idle.txt 格式、減少動態、iris_mood → 表情、換說話者、assets/iris/*.png 取代（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/thought_box_test.gd
# 思考屬於工作階段：@review 語法、跑完序章後看各個已結束的工作階段（待機中＋最後一句／回顧、條件、#N、一次一句）、閒置台詞只在進行中、
#   看過去的工作階段時進行中出現新思考（提示＋點一下返回）（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/session_thoughts_test.gd
# 提示 agent：@hint 語法（工作階段欄、seen() 錨點、錯誤）、單一價錢、免費的「沒有新的」與重看（Token 不變、紀錄有標記）、
#   錨點那則訊息出現前沒有提示／出現後才有、訊息還在出現時不給、只看正在看的工作階段（角色#N、已結束的工作階段）、台詞不連續重複、
#   按鈕＝檢視面板右上角的「助手 · 20」（Q、顯示 20、LYCORIS 底色方角、不壓框線）、支援面板（滑出到右欄同一個位置、logo 不是頭像、標題／對話名稱、×／Esc／Q 關閉、點／Space／Enter 一句一句、▼、
#   -20 Token 在面板旁且不蓋選項）、IRIS 區完全不變（不換頭像、不換紅色、不進思考紀錄）、IRIS 等著的那句還在等、F9 換色、
#   窄版（標題列按鈕、抽屜位置、停在選項上方、和抽屜互斥）、Token 不足、章節結束時停用並關閉（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/hint_test.gd
# 左上角 logo：寬（標誌＋IRIS＋v2＋副標）／中（沒有副標）／窄（只有標誌、置中）、葉片不重疊、App 圖示存在（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/brand_test.gd
# 提示 agent v2 與 logo 截圖（會開視窗）：hint2_none（沒有新的）、hint2_hint（提示）（1280×720、520×760）、
#   brand／brand_zoom（1280×720、1024×720、520×760，左上角放大 3 倍）、brand_icon_256（App 圖示）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_hint2.gd
# 2026-12 UX 修正截圖（會開視窗）：ux_thought_more（▼）、ux_popup_choice、ux_hint、ux_standby、ux_review（1280×720、520×760）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_uxfix.gd
# LYCORIS 支援面板截圖（會開視窗）→ tests/screenshots/support/：support_<主題>_1280x720／520x760（三套主題，面板開著＋選項）、
#   support_none_bloom（沒有新的）、support_tools_bloom（工具列三格＋右上角「助手」；1024×720 中版；窄版標題列）、
#   support_logo_zoom_<主題>（標題帶放大 4 倍）、support_tile_zoom_bloom（「檢視」列放大 4 倍）、support_mark_sizes（logo 16～128px）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_support.gd
# 回饋提示：位置規則（上方→下方→兩側、限制在畫面內、避開、堆疊）、1280×720 與 520×760 實際操作：
#   選項花費出現在點的選項上方且不蓋住任何選項、E 標記失敗出現在選取的文字旁、多個不重疊、1.5 秒後消失（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/popup_test.gd
# 擷取：@hotspot／@clue 選項解析、錨點語法、花費與上限、框選成功／失敗／太大、右鍵、條件、三種寬度的錨點位置、擷取模式、檔案／行事曆／表格／信件錨點（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/capture_test.gd
# 擷取截圖（會開視窗）：capture_drag_1280x720 / 520x760（拖曳中＋花費）、capture_oversize（紅框）、capture_flash（快門）、capture_board_1280x720 / 520x760（照片卡）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_capture.gd
# IRIS 區截圖（會開視窗）：1920×1080／1280×720／900×700／520×760 各有 iris_thought（思考＋選項）、iris_idle（閒置台詞）、
#   iris_uneasy、iris_history、iris_capture；窄版另有 iris_drawer；1280×720 另有 iris_quiet、iris_alert（glitch）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_iris.gd
# 程式畫的頭像：IRIS 與（舊的、現在沒用到的）LYCORIS 各 6 種表情（大／小；不用 assets 的圖）→ iris_portrait_states.png
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_portrait.gd
# 狀態（presence）指令、陳立的狀態轉換、頭像與標題列不閃爍（90 個畫面不重畫）、IRIS 串流速度、音效檔取代（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/presence_test.gd
# 狀態點截圖（會開視窗）：陳立「已停用」與「啟用中」兩個時刻，1280×720 與 520×760 → tests/screenshots/presence_*
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_presence.gd
# 截圖（會開視窗）：1920×1080、1280×720、1100×700、900×700、520×760 → tests/screenshots/
#   另含 board_*（推論板，1920／1280／900／520）、chat_lin_*（IRIS 主控台區塊、思考、時間戳）、
#   inspector_*（檢視面板有多條線索＋推論＋檔案；窄版是打開的抽屜）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot.gd
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot.gd -- scale=1.5   # 模擬 HiDPI
# 只截推論板（會開視窗、不跑劇本，較快）：文字／圖片／檔案卡、拉線中、推論失敗 → board_demo_*
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/board_screenshot.gd
```

自動測試**無法**測到（請手動確認）：

- 實際用滑鼠拖曳選取文字、右鍵標記的手感、縮放視窗時的拖曳過程。
- 推論板：拖曳時的手感與預覽、拖到板子邊緣、很多張卡片時的捲動、觸控螢幕。
- 推論板外觀：紅線下垂的程度、紅線從卡片底下穿過是否自然、紙張歪斜角度、暗角強度（在實際螢幕亮度下）；
  卡片很多、連線交錯時是否仍看得清楚；滑鼠移上去時陰影變化。
- **音效的聽感**（人類訊息音是否悅耳、IRIS 打字聲是否太長／太吵、整體音量、嗡鳴是否太明顯）、靜音是否真的無聲、換上真實音檔後的音量。
- **動畫的節奏**（IRIS 串流速度的感覺、標題卡停留時間、滑入距離）；截圖只能看靜止畫面。
- **頭像與標題列是否完全靜止**（包含陳立的工作階段；只有游標 `▌` 會閃）。
- **狀態點**在不同縮放／窄版下是否清楚。
- 4K／HiDPI 下推論板的版面。
- **IRIS 區**：逐字出現的速度（45 字／秒）與 `think` 音效的感覺；每句都要點一下的節奏（序章林以真開場有連續 3 句教學提示）；
  ▼ 的大小與位置是否明顯；真實滑鼠「點一下」與「拖曳選字」的分界（6px）是否順手；思考停留 18 秒再換閒置台詞的時機；閒置台詞 20–40 秒換一次會不會太吵；
  頭像轉動／眨眼／glitch 跳動的感覺（截圖是減少動態的靜止畫面）；IRIS 區佔掉的高度在 1280×720 下聊天區是否還夠用；
  在 IRIS 區拖曳選取文字的手感；窄版很長的一行思考（超過 IRIS 區高度時要用滾輪捲）。
- **字級與檢視面板**：實際螢幕上 16px 內文／18px 思考的閱讀感；工具列圖示在 HiDPI 下是否清楚；
  檔案列 hover 的感覺；線索很多（> 10 條）時面板捲動是否順手；英文介面（標籤較長）時工具按鈕是否放得下。
- **提示 agent**：工具列的右上角的「助手 · 20」與 `Q` 是否容易找到；支援面板滑出（0.24 秒）的節奏、面板蓋住檢視面板會不會讓人找不到 Token／線索；
  小彼岸花 logo 在實際螢幕上是否認得出來（16–22px）；20 Token 的價格；LYCORIS 的語氣（資深同事、乾的幽默）是否讀起來像一個人；
  「沒有新的」按太多次會不會煩；錨點時機（例如林以真的便條訊息一出現就能問）是否太早或太晚；一句一句點的節奏。
- **Logo**：光圈標誌在實際螢幕（HiDPI／一般）上是否清楚、和 IRIS 頭像的花瓣是否搭；字標「IRIS」字距；工作列上的視窗圖示。
- **回饋提示**：1.5 秒是否太快；在選項上方跳出時會不會擋到正在看的對話。
- **2026-12 UI 審查**：選項的 hover／按下手感與「11 Token」欄是否好讀（窄版選項會換行比較多）；選項托盤的亮度；訊息分組後時間戳是否還夠用；
  推論板卡片拿起／放下／吸附的手感與 `card_drop`／`pin`／`success` 的聽感；聚焦 2.4 秒的長短；「目前的疑問」出現時的回饋提示會不會太搶；
  頭像探出框的樣子（花瓣蓋過框線）在各種螢幕亮度下是否好看。
- **擷取**：真實滑鼠拖曳框選的手感、十字游標；右鍵誤觸扣分是否太嚴（例如在訊息泡泡上隨手右鍵）；快門閃光與 `capture` 音效的感覺；
  HiDPI（縮放 ≠ 1）時截圖範圍是否對準。
