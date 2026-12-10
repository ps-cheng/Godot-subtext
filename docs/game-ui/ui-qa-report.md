# Game UI QA — 新美術方向：花漾服務台

## 結論

**完成 design → implement → polish → in-engine QA。** 本次不沿用 0cc1a10 的冷暗設備配色結論，三個舊主題已移除。先提出三案、在同一劇本狀態做實機靜態比較，再選 **花漾服務台 `bloom`** 為預設並加強色域與互動。

- **花漾服務台**：薰衣草 `#bca0e9` 左欄／薄荷 `#a7ddc8` 右欄／向日葵 `#ffd266` 身份卡／紫色 `#d1bcf6` 內心舞台／奶油 `#fff7e6` 閱讀面；圓角、墨邊、短硬陰影的琺瑯按鍵。
- **夜班遊樂場**：葡萄紫 `#4d286a` 機殼／孔雀綠 `#1e484b` 側板／紫羅蘭 `#492783` 舞台／萊姆 `#d7ff85` IRIS；直角、斜刻線、細亮邊。
- **橘印調查局**：杏橘 `#edbb82` 左欄／芥末 `#f3d478` 右欄／鮭魚 `#f2b69b` 身份卡／杏桃 `#f6c58f` 舞台／象牙 `#fff1d8` 閱讀面；方角、雙底線、尺標、無按鍵投影。

推薦花漾：紫／黃／綠與既有卡通 IRIS 是同一個產品世界；奶油面適合比對文字，草稿有可按的重量；02:13 的死者帳號在太友善的公司產品裡形成不協調，而不是用全黑代替驚悚。這是設計判斷，**不是玩家偏好研究或 boss 已批准**。

## 工作流程與參考

- 讀世界觀、機制、UI 說明、既有 UI 與主題／測試架構，使用 Godot Control/Theme，不重建 UI stack。
- 重新讀技能的 visual-direction、genre-archetypes、reference-case workflow/library、interaction-feedback、component-recipes、QA rubric。
- 主參考 **Persona 5**：以少量一致圖形規則讓選單表演角色／產品身份，不複製其紅黑白、拼貼、專有字型或轉場。
- 輔參考 **Animal Crossing**：友善形狀但控制／確認明確，不複製角色、葉子、配色或音效；**Slay the Spire**：提交前費用可見、草稿／focus／pressed／disabled 分開，不複製卡框與手牌布局。
- 三案例都是技能庫 **seed-observation**；未冒稱直接遊戲擷取或 source-verified。
- 初案與色域位置見 `art-direction-proposals.md`；新鎖定見 `visual-direction-lock.json`；輸入／表面清單見 `ui-surface-inventory.json`。舊報告由 Git 歷史保留，不再當作本次配色限制。

## 實作與修整

| 表面／檔案 | 變更與理由 |
|---|---|
| `ui_theme.gd` | 36 語意角色＋三種 finish（圓角、泡泡、邊線、投影）；真正的大面積色域、亮暗墨色、opaque IRIS 回覆；Popup/Tooltip 也有主題 |
| `surface_finish.gd` | 引擎畫靜態三圓珠／斜刻線／尺標，依主題形成同一表面文法，不加 per-frame redraw 或輸入層 |
| `main.gd` | 表頭底帶、身份卡與 rails；不淡化歷史工作階段文字；0 數量改用可讀次要墨、不再 alpha 0.55；F9 in-place 重套 layout，保留狀態 |
| `choice_button.gd` | 亮底 hover 加深墨而非漂白；固定成本欄、獨立焦點環；停用壓平、紅成本＋Token 不足 tooltip；不改劇本／費用 |
| `thought_box.gd` | LYCORIS **整個舞台**換色；名牌、頭像與文字共同標示說話者；uneasy/alert 混入 6% 心情色；提示／紀錄可取得焦點；待機證據改用可讀次要墨 |
| `brand_logo.gd` | 徽章用對應亮／暗底，不讓深墨落在半透明舊青底上 |
| `feedback_popups.gd` | opaque 主題底／較合適的陰影；縮窗時收掉失效舊錨點，修掉暫時 offscreen popup |
| 窄欄／抽屜 | 只把窄欄內距改為 7px，**不改** 72px 欄寬或 34px 頭像，修掉舊 desktop padding 導致的頭像／presence 裁切；抽屜沿用同一色域與正文 |

**鎖定結構保持**：左工作階段／中聊天／右檢視或抽屜／底部全寬 IRIS 區＋六角探出肖像；所有人類共用靠左泡泡、IRIS 靠右；選項為草稿＋成本欄。頭像 PNG、軟木、紙卡、圖釘與紅線、Noto Sans TC／JetBrains Mono 不變。無生成／替換素材、無新音效／裝飾動畫、無 audit/token glitch。

## 最終驗證

環境：**Godot 4.6.1 stable / Windows / Compatibility OpenGL / RTX 3060 Ti**。視覺擷取非 headless，scale override 1.0，主矩陣使用 R 的靜態狀態。

1. 先 `--headless --path . --import`：exit 0。
2. **所有 14 個 `tests/*_test.gd`**：14/14 exit 0。
3. **`run_story.gd -- prologue`、`ui_smoke.gd`**：2/2 exit 0。合計 **16/16**。
4. **`screenshot_palettes.gd`**：非 headless exit 0；31 張原尺寸 PNG＋1 張 contact sheet。
5. `git diff --check`；JSON 解析；新鎖定 hex 與 UITheme 三欄逐一比對。

### 回歸重點

- `palette_test.gd`：三個新 id／舊設定安全回退；36 token 逐一解析；全部閱讀面（包括彩色左／右欄、tray、section、LYCORIS 底）上的正文／時間／次要文字 ≥4.5:1。最低值 **花漾 4.82:1、夜班 5.26:1、橘印 5.08:1**。
- 同測試另檢查 header 狀態文字、logo／副標、clue highlight、IRIS 回覆／思考、實際 LYCORIS 名牌與正文、uneasy/alert、hover/pressed、解鎖選項 hover 墨與待機名牌的混色對比；不同 finish 不只是 hue。
- 實際送 **F9**，驗證 `settings.cfg`；開著檔案／LYCORIS／板子草稿與手擺卡位時切換，Token、選項節點與 callbacks、卡片 instance／位置、草稿與插話紀錄不變，測試後還原偏好。
- `polish_test.gd` 保留 **13px 下限**；把舊「閱讀面必須最暗／時間必須更亮」的假設改為亮暗雙模式的層次與實際對比，不降低 4.5:1 門檻。
- `surface_separation_test.gd`：同斷點縮窗、右邊捲軸通道、草稿與成本、窄欄頭像完整／抽屜止於 IRIS 區。對比公式改為亮／暗均適用的 max/min。
- `popup_test.gd`：既有定位／堆疊／選項避讓／1.5 秒生命週期，加縮窗中斷不保留失效坐標。
- `inspector_test.gd`：0 徽章使用次要墨且 alpha 1，而非失去對比的透明化。
- 有些既有負面 fixtures 會刻意輸出 parser/mood errors；部分測試有 ObjectDB-at-exit warning；最終 exit codes 全為 0，capture 無 script error。

## 已親自查看的視覺證據

根目錄：**`tests/screenshots/artdir/`**（依專案規則 gitignored；已提交重現腳本）。

- **`contact_sheet.png`**：1920×2040，三欄花漾／夜班／橘印；五列聊天選項、板子、填入線索的 inspector（檔案列有 focus）、LYCORIS、520×760 聊天。原尺寸 `{bloom,nightshift,risograph}_{chat,board,inspector,lycoris,narrow_chat}.png`。
- 三案另有 **`*_drawer.png`**，520×760 的右側抽屜；已看花漾 drawer 原尺寸。
- 花漾額外 **13 張**：`focus`、`hover`、`pressed`、`disabled`、`feedback`、`file`、`uneasy`、`narrow_lycoris`、`narrow_board`、`wide`（1920×1080）、`medium`（1024×720）、`0213`、`0213_narrow`。
- 逐一查看推薦方向的 hover／pressed／focus／disabled／popup／calendar／uneasy／窄 LYCORIS／板子／MEDIUM／WIDE；也查看夜班 LYCORIS／窄版、橘印聊天／板子／LYCORIS，並反覆看整張聯絡表。
- **hover / pressed** 不是上色合成圖：注入 `InputEventMouseMotion`／真正 held left-down，擷取前斷言 `get_draw_mode()`；暫時斷開提交 callback、在外側 release 後恢復，避免證據腳本推進分支。
- 主要矩陣用實際 prologue 開場＋固定已發現線索 fixture 作可比狀態；popup 顯示成功／失敗的展示文字不冒稱那次有真的做標記。額外 **0213** 是新跑一輪完整 prologue 到陳立帳號的真實選項，不是杜撰聊天。
- 重截修正：提高花漾色域彩度與墨色對比；修聯絡表黑帶；補真實 pointer hover；固定三案思考紀錄數；發現並修掉窄欄頭像裁切，再重截確認。
- 初版三案證據本機留在 `proposals/`；最後 logs 在 `logs/`（import、14 test、story、smoke、capture）。

## 限制／未解事項

- **不是全遊戲 production-ready 認證**：既有 file／history／drawer 的 focus transfer/trap/restore 與等待思考時 Space/Enter 的 hybrid ownership 仍未重設。新增提示／紀錄可見焦點並不等於完整鍵盤操作認證。
- 只驗證 Windows 桌面鍵鼠與窄視窗；沒有宣稱觸控、手把、螢幕閱讀器、實體 HiDPI／4K 或完整音效聽感測試。
- 窄板子／檔案內容可捲動是設計；本次不增加被既有規格拒絕的 calendar 橫向提示，也不自動捲到證據。
- 三案與推薦仍需 boss 的美術選擇／實際遊玩回饋；新鎖定是本次實作的方向，不宣稱已有外部批准。
- PNG 與 logs 是本機 ignored 證據；若要跨機 review，需另外封存 `tests/screenshots/artdir/`。`project.godot` 不納入本次提交。
