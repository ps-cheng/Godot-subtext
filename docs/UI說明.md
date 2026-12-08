# UI 說明：版面、字體、字級、推論板、訊息層次、動態與音效

介面的顏色、字體、字級、斷點**全部集中在 `scripts/ui/ui_theme.gd`**。
劇本相關的語法（時間、角色外觀、檔案類型）在 `docs/寫作指南.md`。

**快捷鍵一覽**

| 鍵 | 功能 |
|---|---|
| `Tab` | 開／關推論板（`Esc` 也可關閉） |
| `E` / 右鍵 | 把選取的文字標記為線索 |
| 右鍵（沒有選取文字時） | **擷取**滑鼠下的東西（熱區） |
| `C` | 進入／離開**擷取模式**：拖曳框選一塊畫面（右鍵、`Esc` 也會取消） |
| `H` | 開／關 IRIS 思考紀錄（也可以點左下角 IRIS 區的頭像） |
| `F` | 快轉（打字、動畫都縮短） |
| `M` | 靜音／取消靜音（會記住） |
| `R` | 減少動態（會記住） |
| `Ctrl` + `+` `-` `0` | UI 縮放 |
| `Esc` | 取消擷取模式／關閉思考紀錄／推論板／檔案／抽屜 |

---

## 響應式版面（像網頁一樣重新排版）

視窗可以任意縮放。文字永遠以「最終大小」重新向量繪製（`content_scale_factor`），
**不會**被點陣放大縮小而變糊。斷點以「邏輯寬度」（視窗寬度 ÷ UI 縮放）判斷，常數在 `UITheme.BP_*`：

| 模式 | 邏輯寬度 | 版面 |
|---|---|---|
| **寬** WIDE | ≥ 1280 | 三欄：工作階段清單 240／聊天（自動撐滿）／檢視面板 320 |
| **中** MEDIUM | 960 – 1279 | 三欄，但左欄 208、右欄 264 |
| **窄** NARROW | < 960 | 左欄縮成 72 寬，只剩頭像；右側「檢視面板」變成**抽屜**：標題列右側的「檢視 · Token xxx」按鈕開關，Esc 或點旁邊的暗處關閉 |

- **IRIS 區**：三種模式都一樣，畫面最下方一整條（見「IRIS 區」）。三欄（含窄版抽屜）都只到 IRIS 區的上緣為止。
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
| `FS_S` | 13 | 次要文字、權限標籤、思考紀錄 |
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

## 訊息層次

| 發話者 | 外觀 |
|---|---|
| 人類 | **無襯線字體**、圓角**泡泡**；名字旁有時間戳；從左側滑入 |
| **IRIS 輸出** | **等寬字體**、**扁平主控台區塊**（無圓角泡泡，左側青色細線）；`>` 提示符號 + 逐字打出 + 游標 `▌`；時間戳；最後一則輸出的游標會持續閃爍直到下一則訊息 |
| IRIS 思考（`思考:`） | **不寫進對話紀錄**，而是出現在畫面底部的 **IRIS 區**（見下一節）—— 內心獨白，對話對象看不到 |
| 系統（`系統:`） | 置中、極小的灰色等寬字 |
| 選項按鈕 | 「IRIS 候選輸出」：等寬字、`>` 開頭、左側色條。**◆ 青色**＝推論／線索解鎖、**■ 黃色**＋（權限名）＝權限解鎖、結尾 `· 數字`＝Token 花費。（樣式：`UITheme.V_CANDIDATE`） |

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
| `ZONE_RATIO` | 0.25 | 寬／中版：IRIS 區高度＝視窗高度 × 0.25 |
| `ZONE_RATIO_NARROW` | 0.2 | 窄版（< 960） |
| `ZONE_MIN_H` / `ZONE_MAX_H` | 80 / 300 | 高度上下限 |
| `PORTRAIT_RATIO` | 1.5 | 頭像高度＝IRIS 區高度 × 1.5，所以上面 1/3 會**凸出** IRIS 區 |
| `PORTRAIT_MAX_W` | 0.34 | 頭像最寬佔視窗寬度的 34%（窄版會因此縮小；IRIS 區跟著變矮，維持 1.5 倍） |
| `PORTRAIT_MIN_H` | 120 | 頭像最小高度 |
| `FRAME_GAP` | 6 | 頭像框和 IRIS 區邊線之間的間距 |

實際大小（縮放 100%）：1920×1080 → IRIS 區 270、頭像 405；1280×720 → 180／270；900×700 → 140／210；520×760 → 136／204。

- IRIS 區橫跨**整個視窗寬度**；左欄、聊天、檢視面板（窄版抽屜）都只到它的上緣。
- 頭像是**尖頂六角形**（寬：高＝0.866：1），貼在左下角。IRIS 區的上邊線不是直線：從左邊沿著頭像框的左上、右上斜邊**繞過頭像**，
  再沿右側直邊下來，接著一路直線到右邊（右上角切一個小斜角）。邊線是心情色的細線＋很淡的光暈，下面有一條更淡的細線與幾個刻度。
- 凸出的部分不會蓋到東西：左欄內容（工作階段清單、快捷鍵提示）在頭像上方結束（左欄底部保留一塊 `ThoughtSpacer`）；
  聊天欄如果延伸到頭像上方（中版、1280 以下、窄版），**最下面那一列**（「正在輸入…」與選項）會往右縮到頭像右側，
  而且至少和凸出部分一樣高，所以對話紀錄一定在頭像上方結束（選項靠下對齊，貼著 IRIS 區）。1920 寬時聊天欄置中、不需要讓位。
- toast 在 IRIS 區上方；擷取模式的提示在頭像頂端上方。

### 思考

- 右側是文字區：上面一個**名牌**（「IRIS · 內部推理」，左側色條，心情色）＋右邊「紀錄 H · 數量」按鈕；下面是思考文字。
- 字很大，像遊戲對話：`UITheme.THOUGHT_FS`（寬 21／中 19／窄 15），無襯線字，每行前面一個心情色的 `›`。
- **逐字出現**：每秒 `THOUGHT_CPS`（45）字，劇本會等這行出現完再往下走；**點文字**可以立刻顯示完。
  快轉（`F`）、減少動態（`R`）時直接顯示。出現的過程中頭像是「思考中」（花瓣慢慢轉）。
- 連續的幾行 `思考:`（中間沒有別人的訊息）算**同一串**，一起顯示，最多 `MAX_LINES`（4）行，舊的行變暗；
  放不下時只顯示放得下的最新幾行（不會出現被切一半的行；全部都在紀錄裡）。下一串思考會**取代**這一串。
- 一串思考的開頭：淡入＋頭像外框一圈脈衝＋`think` 音效（快轉時不播）。
- 思考會留著，直到：下一串思考、開新的工作階段，或**對話已經往下走**（之後有別的訊息）且過了 `THOUGHT_HOLD`（18 秒，快轉減半）。
  滑鼠停在文字上、正在看紀錄時不會計時。之後換成閒置台詞。
- **可標記**：思考文字可以選取，按 `E`／右鍵標記，規則和訊息一樣（`[clue=…]` 才算、沒有線索扣 5）。來源標籤：「IRIS（思考）」。

### 閒置台詞

- 沒有正在顯示的思考時（開場、思考結束後、新的工作階段），文字區顯示一句**閒置台詞**，例如「（運作中……）」。
  每 `IDLE_MIN`–`IDLE_MAX`（20–40）秒換一句，不會連續同一句；字比思考小、顏色比較暗（`UITheme.V_IDLE`）。
- 台詞放在 `story/zh_TW/iris_idle.txt`，格式見 `docs/寫作指南.md`「IRIS 閒置台詞」（可以限定章節、心情，指定頭像表情）。
- 緊張的場面：劇本寫 `do iris_quiet(true)`，閒置時只顯示「……」（`QUIET_TEXT`），`do iris_quiet(false)` 恢復。思考照常顯示。
  序章：陳立的工作階段整段 quiet。

### 頭像（IrisPortrait）

- 吉祥物：**花朵頭的人形**，頭是一朵鳶尾花，花瓣像相機光圈圍著中間的一隻眼睛（3 片淺紫的後瓣＋3 片深紫、帶黃色條紋的前瓣）；
  莖當脖子，藍色西裝、白襯衫、葉子形狀的領帶、掛著識別證。
- 目前是**程式畫的佔位圖**，風格照美術方向：粗黑描邊、平塗色＋**一個**陰影色（賽璐璐），比冷色的介面鮮豔。
- 表情（`IrisPortrait.STATES`）：

| 狀態 | 什麼時候 | 樣子 |
|---|---|---|
| `neutral` | 預設（心情 calm／cold） | 花瓣張開，偶爾眨眼 |
| `thinking` | 思考文字出現的過程中（心情是 calm／cold 時） | 花瓣慢慢旋轉，眼睛往右上看 |
| `happy` | 閒置台詞標了 `[face=happy]` | 花瓣張大、眼睛笑成 ∩、腮紅 |
| `uneasy` | `do iris_mood("uneasy")` | 花瓣半閉、眼皮蓋住上半、瞳孔縮小往旁邊看 |
| `glitch` | `do iris_mood("alert")` | 整張圖分成幾條橫帶左右錯開、彩色雜訊條、眼睛打叉 |

  `thought_box.face_override = "happy"` 可以強制指定（給之後的劇本／提示 agent 用，`""` 還原）。減少動態時不轉、不眨眼、雜訊不跳動。
- **換成正式的圖**：把 PNG 放到 `assets/iris/<狀態>.png`（`neutral.png`、`thinking.png`、`happy.png`、`uneasy.png`、`glitch.png`），
  有圖就用圖、沒有就用程式畫的；某個狀態沒有圖時先用 `neutral.png`。圖片會**裁成六角形**（等比放大到填滿、置中）。
  建議尺寸 **866×1000**（六角形的比例 0.866：1）；臉放在離上緣約 40% 的地方；四個角會被六角形切掉，不要放重要的東西。
  `glitch.png` 存在時，上面仍會疊彩色雜訊條。
- 點頭像＝開／關思考紀錄。

### 心情、紀錄、換說話者

- **心情（mood）**：`do iris_mood("calm" | "cold" | "uneasy" | "alert")` 改變 IRIS 區邊線、頭像框、名牌的顏色（青／冷灰／琥珀／紅）＋頭像表情。
  顏色在 `ThoughtBox.MOODS`、表情在 `ThoughtBox.MOOD_FACE`；名稱清單在 `ChatRunner.IRIS_MOODS`（兩邊要一致）。
- **思考紀錄**：點 IRIS 頭像、「紀錄 H」或按 **`H`**。列出這次遊玩的**所有**思考，依工作階段分組（`— 名字　時間`），每行前面是當時的 `HH:MM`。
  紀錄面板出現在頭像上方。點外面、`Esc`、「關閉」關掉；開推論板／檔案／結束畫面時會自動關閉。紀錄裡的文字也可以標記。
- **換成另一個 AI（給之後的提示 agent 用）**：IRIS 區只有**一個頭像位置**。
  先用 `thought_box.add_speaker("v1", {name, head, color, shape, image, sound})` 登記外觀，
  再用 `thought_box.set_speaker("v1")` 把**同一個頭像**換成那個 AI 的樣子（`shape`：`hex`／`diamond` 幾何圖形，或 `image` 放一張圖，一樣裁成六角形），
  IRIS 區邊線、頭像框、名牌顏色與文字也一起換；`set_speaker("iris")` 換回 IRIS。
  `add_thought(…, by = "v1")` 會自動切換（換人時一定開新的一串）；開始新的工作階段（`clear_bubble()`）會自動換回 IRIS。
  紀錄裡其他 AI 的行前面會有名字標籤。目前劇本語法沒有開放這個功能（提示 agent 尚未實作）。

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
- **擷取模式（`C`，或檢視面板的「擷取畫面（C）」按鈕）**：畫面變暗、游標變十字，底部出現說明條（框到底部時說明條會跳到上方）。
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
- **減少動態 `R`**：所有動畫與串流顯示都改成瞬間完成、不顯示標題卡、游標不閃爍、頭像 ghost 不閃爍。設定存在 `user://settings.cfg`；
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
| `click` | 任何按鈕 | 極短、很輕的圓潤滴聲 |
| `error` | 標記失敗、推論失敗、遊戲結束 | 兩個下行的低音（低通，圓潤） |
| `clue` | 標記線索成功 | 兩個上行鈴聲（C5→G5） |
| `success` | 推論成立、章節結束 | 三音上行琶音 |
| `think` | IRIS 區出現一串新的思考（快轉時不播；同一串思考只響一次） | 一個很輕、偏高的玻璃音（G6），慢起音、微微下滑，約 0.4 秒 |
| `capture` | 擷取成功（和 `clue` 一起） | 柔和的相機快門：兩下低通的「喀」聲（開／關），約 0.16 秒 |
| `hum` | 一直循環的環境嗡鳴 | 55 Hz 雙音緩慢拍頻，4 秒無縫迴圈，音量極低 |
| `tick0` `tick1` `tick2` | （遊戲不直接播放）單一鍵盤敲擊，只是合成 `iris_reply` 的材料 | 輕柔的低通雜訊＋圓潤低頻 |

人類「正在輸入…」的過程**沒有聲音**；IRIS 回覆也沒有逐字的「答答答」。

**密度限制**：同一個音效在最短間隔內（`sfx.gd` 的 `MIN_GAP`：`notify` 0.45 秒、`iris_reply` 0.5 秒、`click` 0.06 秒、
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
- 標題列名字下方的文字就是狀態文字，顏色跟著狀態；沒有自訂文字時顯示預設：`● 線上` `● 閒置` `● 請勿打擾` `● 離線`（工作階段結束且離線時顯示「工作階段已結束」）。滑鼠移到清單項目上也看得到。
- 顏色：`UITheme.PRESENCE_ONLINE / IDLE / DND / OFFLINE`；文字：`localization/ui.csv` 的 `UI_STATUS_*`。
- 劇本怎麼控制（`@character presence=…`、`do presence(…)`）見 `docs/寫作指南.md`。狀態存在 `GameState.presence`，改變時發出 `presence_changed`。

### 頭像閃爍（已修正的 bug）

**原因**：`Avatar` 為了 ghost（陳立）效果寫了 `_process`，內容是透明度脈動＋隨機「故障」閃爍＋橫向抖動；
Godot 只要腳本定義了 `_process`，節點進入場景樹時就**自動開啟處理**，而 `setup()` 裡關掉的 `set_process(false)` 發生在進入場景樹之前，被覆蓋了。
結果**每一個**頭像（包含左側清單的全部）都在跑 ghost 的閃爍。（不是清單被重建、也不是 tween。）

**修正**：`Avatar._ready()` 重新同步處理狀態；現在只有 `flicker = true` 的 ghost 頭像才會動，而 `flicker` 只有**標題列頭像**會開。
左側清單的頭像永遠是靜態的（ghost 只是灰階虛線外觀）；一般角色的頭像不會有任何動畫。標題列的 ghost 閃爍（頭像與狀態列）維持輕微，且**會被「減少動態 `R`」關掉**。

---

## 檔案結構

| 檔案 | 內容 |
|---|---|
| `scripts/ui/ui_theme.gd` | 色盤、字體、字級、斷點、Theme |
| `scripts/ui/main.gd` / `scenes/main.tscn` | 主畫面、版面切換、對話與檢視面板、時鐘、標題卡 |
| `scripts/ui/evidence_board.gd`、`board_card.gd`、`board_canvas.gd` | 推論板（面板、卡片基底與拖曳、軟木板／紅線／圖釘） |
| `scripts/ui/board/` | 推論板的卡片種類（`board_cards.gd` 對照表）與外觀（`board_style.gd`） |
| `scripts/ui/motion.gd`、`prefs.gd` | 動畫時間（快轉／減少動態）、玩家偏好（靜音、減少動態） |
| `scripts/autoload/sfx.gd`、`assets/sfx/` | 音效（程式合成，可用 `assets/sfx/<名字>.wav|ogg` 取代）、bus、靜音 |
| `scripts/ui/avatar.gd` | 圓形頭像（`ghost` 灰階、標題列閃爍、狀態點） |
| `scripts/ui/thought_box.gd`、`iris_portrait.gd`、`iris_idle.gd` | IRIS 區（版面、思考、閒置台詞、紀錄、心情、換說話者）、六角形頭像（程式畫的吉祥物／圖片）、閒置台詞檔 |
| `scripts/ui/capture_rules.gd`、`hotspots.gd`、`capture_layer.gd` | 擷取：常數與規則、熱區錨點的解析、擷取模式的畫面 |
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
# IRIS 區：思考不進對話紀錄、同一串、逐字出現（點擊跳過）、紀錄（H／頭像）、可標記、5 種視窗大小的版面（選項／對話／左欄／抽屜／擷取提示都不碰到 IRIS 區與凸出的頭像）、
#   閒置台詞與 iris_quiet、iris_idle.txt 格式、減少動態、iris_mood → 表情、換說話者、assets/iris/*.png 取代（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/thought_box_test.gd
# 擷取：@hotspot／@clue 選項解析、錨點語法、花費與上限、框選成功／失敗／太大、右鍵、條件、三種寬度的錨點位置、擷取模式、檔案／行事曆／表格／信件錨點（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/capture_test.gd
# 擷取截圖（會開視窗）：capture_drag_1280x720 / 520x760（拖曳中＋花費）、capture_oversize（紅框）、capture_flash（快門）、capture_board_1280x720 / 520x760（照片卡）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_capture.gd
# IRIS 區截圖（會開視窗）：1920×1080／1280×720／900×700／520×760 各有 iris_thought（思考＋選項）、iris_idle（閒置台詞）、
#   iris_uneasy、iris_history、iris_capture；窄版另有 iris_drawer；1280×720 另有 iris_quiet、iris_alert（glitch）
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_iris.gd
# IRIS 頭像的 5 種表情（大／小）→ iris_portrait_states.png
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_portrait.gd
# 狀態（presence）指令、陳立的狀態轉換、頭像不閃爍、IRIS 串流速度、音效檔取代（headless）
Godot_v4.6.1-stable_win64_console.exe --headless --path . -s res://tests/presence_test.gd
# 狀態點截圖（會開視窗）：陳立「已停用」與「啟用中」兩個時刻，1280×720 與 520×760 → tests/screenshots/presence_*
Godot_v4.6.1-stable_win64_console.exe --path . -s res://tests/screenshot_presence.gd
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
- **音效的聽感**（人類訊息音是否悅耳、IRIS 打字聲是否太長／太吵、整體音量、嗡鳴是否太明顯）、靜音是否真的無聲、換上真實音檔後的音量。
- **動畫的節奏**（IRIS 串流速度的感覺、標題卡停留時間、滑入距離）；截圖只能看靜止畫面。
- **頭像是否還會閃爍**（左側清單應完全靜止；只有陳立的標題列會輕微閃爍）。
- **狀態點**在不同縮放／窄版下是否清楚。
- 4K／HiDPI 下推論板的版面。
- **IRIS 區**：逐字出現的速度（45 字／秒）與 `think` 音效的感覺；思考停留 18 秒再換閒置台詞的時機；閒置台詞 20–40 秒換一次會不會太吵；
  頭像轉動／眨眼／glitch 跳動的感覺（截圖是減少動態的靜止畫面）；IRIS 區佔掉的高度在 1280×720 下聊天區是否還夠用；
  在 IRIS 區拖曳選取文字的手感；窄版很長的一行思考（超過 IRIS 區高度時要用滾輪捲）。
- **擷取**：真實滑鼠拖曳框選的手感、十字游標；右鍵誤觸扣分是否太嚴（例如在訊息泡泡上隨手右鍵）；快門閃光與 `capture` 音效的感覺；
  HiDPI（縮放 ≠ 1）時截圖範圍是否對準；陳立的標題列頭像會閃爍（ghost），截圖剛好拍到半透明的機率。
