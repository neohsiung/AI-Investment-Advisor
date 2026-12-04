# 開發辦法（dev-standard）

適用於 litov、investment-advisor、hermes-investment-agent，以及之後新開的 repo。每個 repo 用 `tools/sync.py` 把下方〈給 agent 的精簡版〉帶進自己的 AGENTS.md 與各家 agent 規則檔，repo 自己的差異寫在 overlay，不改這份。雇主的 repo、規則檔同事共用的 repo，用影子導入：規則由全域帶，本 repo 只放版控看不到的工具設定，見 §9。

寫法延續 hermes：**規則是帳單。** 每條附來由，指到哪個 repo 的哪次事件。說不出來由的規則，下一個人會把它當成偏好刪掉。

## 怎麼讀

- 〈給 agent 的精簡版〉是會被同步出去、每個 session 都讀到的那段。只放「會改變下一個動作」的句子。
- 後面各節是全文：規則、為什麼、怎麼檢查。改精簡版之前先改全文。
- 檢查方法寫不出來的規則不收。沒有檢查方法的原則只是口號。

<!-- AGENT-RULES:BEGIN -->
## 開發辦法（精簡版，由 dev-standard 同步，不要在這裡改）

**分支與 PR**
- 不在 main commit、不 push main。一個任務一個分支；會寫檔的 session 或 agent 各用自己的 worktree（`.dev-standard/bin/wt.sh new <type>/<描述>`），唯讀的不開；已在 app 開好的 worktree 裡就直接用，`wt.sh new` 會偵測並沿用。分支前綴：`feat|fix|refactor|docs|chore|test|ci`，或該 repo 的組織前綴（例：`eng/`、`product/`）；app 給的分支名照用。
- 一個 PR 一個連貫範圍：合併後系統自洽。重構與行為改變分開 commit。
- PR 第一行寫風險級 `R0`–`R3`；有 issue 就寫 `Refs #N`（完全做完才用 `Closes #N`）；結尾寫 `DERIVED:` 一行，加上「通用？是／否」。
- 合併依風險級（見下方〈風險級〉合併表），一律 merge commit、不 squash。疊起來的 PR 每一個都合進 main。
- main 與共用分支不 force push。自己的 feature 分支整理歷史後，用 `--force-with-lease=<分支>:<遠端舊 SHA>` 推，推完讀回遠端 SHA 確認等於本機。
- 只做 `git mv` 的 commit 單獨放；有這種 commit 的 PR 不 squash，否則 `git log --follow` 追不回搬檔前的歷史。
- PR 合併後不再往同一分支推；要補就從 main 開新分支、新 PR（pre-push hook 會擋）。

**風險級（看錯了要付多少，不看信心）**
- R0 文件；R1 一般程式、測試、UI；R2 設定、機器會讀的門檻、prompt、schema、migration、部署、hook；R3 會動錢或動正式環境的路徑。
- 宣告風險級：第一行寫腳本算出的級，不自己抬高。只有改到機器會讀的門檻、prompt、設定、schema、部署、hook 才是 R2；只記錄裁決或口徑的文件（含附的 DD）維持 R0，改門檻的規則由「同 commit 附 DD」把關，不靠抬級。不確定先跑 `run.py <PR>` 看算出的級再宣告；宣告高於算出的級要在 PR 寫理由。
- R3 不開放給 agent：只提案、寫 DD，由人核可或自己執行。R2 要附驗證指令與 reviewer 審查。各 repo 的 R2／R3 路徑樣式寫在 `.dev-standard/risk.json`（也寫進 CODEOWNERS）。
- 級數由腳本依改動路徑算出，不信任 PR 宣告：算出的級高於第一行宣告就紅燈；算出 R3 就不自動合併。
- 合併表（本機 `python3 .dev-standard/bin/pr_checks/run.py <PR> [--merge]`，不需要 GitHub Actions）：

| 級（宣告與路徑取高） | 誰合併 |
|---|---|
| R0、R1 | 七項檢查與 CI 全過，腳本合併 |
| R2 | 同上，另加受信任作者在當前 head 留 `REVIEW: PASS <sha>` |
| R3 | 人。腳本印「R3：要人合併」並拒絕 |

- `SCOPE: OK <sha>` 表示說明與改動對得上，每一級合併都要；`REVIEW: PASS <sha>` 表示審過。標記要自成一行：agent 留言的前綴放第一行，標記放下一行，同一行有其他字就不算。兩者都可以由寫 PR 的 session 留，只證明檢查跑過，不證明有第二雙眼睛。要獨立審查，另設一個 gh 身分加進 `risk.json` 的 `trusted_authors`。
- 疊鏈不算衝突，仍要依序合：「無衝突」不把同一疊鏈的 PR 當衝突（細節見 `docs/design/DD-2026-1109-stack-aware-conflict.md`），但每個 PR 都要各自過檢查，由下往上、每一個都合進 main。
- 疊鏈底下那支合併前，疊在它上面的 PR 先改接預設分支：合併刪分支會讓上層 PR 被 GitHub 自動關閉，關了就不能重開或改 base。`run.py --merge` 合併前自動改接，失敗就不合併；人用裸的 `gh pr merge` 時，先 `gh pr list --base <要刪的分支> --state open`，再逐支 `gh pr edit <N> --base <預設分支>`。改接後確認那些 PR 的 CI 有跑，沒有就推一個 commit（DD-2026-1122-stacked-retarget）。

- 裝了 `r3-gate` 的 repo，要人合併的 PR 在 GitHub 上會亮紅的 r3-gate，這是設計，不算 CI 失敗；其他檢查要全綠。
- 根目錄的 `.automerge-off` 是熔斷開關：存在就拒絕自動合併；讀不到它時中止，不當作沒有。檔內寫一條「原因：」與一到多組「解除條件：」加「查法：」（單一只讀指令，回 0 代表成立），`python3 <dev-standard>/tools/fuse_check.py --check .` 逐條跑，只回報可不可解除、不刪檔；空檔或自由文字仍擋合併，只是回「舊格式，請人補」（DD-2026-1124-fuse-unlock-conditions）。合併指令固定 `gh pr merge --merge --match-head-commit <sha> --delete-branch`，不 squash、不用 `--auto`。
- 交給人合併時，上面那條 `gh pr merge` 是 `run.py` 內部用的，不原樣交出去：人的終端機不經 hook，繞過 `run.py` 就沒有合併後 retro。R0、R1 給 `python3 .dev-standard/bin/pr_checks/run.py <PR> --repo <owner/repo> --merge`；R2 先給 `REVIEW: PASS <sha>` 的留言指令，再給同一支 `run.py --merge`；只有 R3、bootstrap、改到檢查工具本身的 PR（`run.py` 會拒絕）才給裸的 `gh pr merge … --match-head-commit <sha> --delete-branch`，並附補 retro 的 `gh pr comment <PR> --repo <owner/repo> --body-file <檔>`（檔內第一行「合併後 retro」，接 `run.py` 那五行，「發生什麼」寫成人合併，不寫腳本合併）。guard.json 有加 `blocked_commands` 那一項的 repo，agent 自己跑 `gh pr merge` 會跳核可，範例見 `components/guard/guard.example.json`。

**模型分層**
- 選模型看「錯了誰會發現、多久發現」，不看角色。內容已定稿、結果能機械讀回比對的用 Haiku：代送已核准的訊息、提醒、查找。有規則可循、錯了有讀回、閘門或下游檢查會發現的用 Sonnet：清單盤點、照規則核可、報表、程式實作、調查型 subagent、多數排程。人在場一起想、產出離開對話而且只有人讀到才會發現錯的用 Opus：規劃、管理判斷、給人看的文字、跨來源整合。
- 主 session 預設 Sonnet（全域 `settings.json` 的 `model: sonnet`）；Opus 當 advisor，用在三個時點：照計畫動手前、同一件事第二次失敗、宣告完成前。角色：查找 `scout`，實作 `implementer`，審查 `reviewer`，卡關設計 `architect`。先用便宜的，失敗才升級；深度 1，同時 ≤4 個；兩個 writer 不碰同一檔。
- 主 session 的 context 超過 400K 就交接開新 session，交接 ≤20K，帶任務、失敗的檢查與 3 個關鍵檔。6 回合內判斷是不是難題，要換 Opus 也開新 session，不在長 context 中途換模型。
- 投入程度（effort）跟著同一個判準走：照稿執行 `low`；有規則可循的排程、查找、調查 `medium`；程式實作與人在場的互動判斷 `high`；advisor、architect、同一件事第二次失敗 `xhigh`；`max` 跟 Fable 一樣只在使用者點名時用。effort 主要影響速度與品質，成本大頭是模型與 context 長度。
- 開新 session、subagent、排程一律寫明 model 與 effort，不繼承主 session；內建的 general-purpose、Explore、Plan 也要帶 `model`。排程沒設模型時跟著 app 當下的預設模型跑，所以每支排程都要在 app 裡設定。
- Fable 只在使用者點名時用，例如 architect 也失敗、或高風險不可逆的決策；不進排程、不讓 subagent 繼承、不做成 agent、不自動升級過去。

**session 編排**
- 一張卡（issue）一個 session。名稱 `<範圍>/<白話描述>（#N）`，範圍由 repo overlay 定；沒有卡的唯讀查詢省略卡號。
- 子卡：工作拆成兩塊以上可各自落地的部分，或要派 session、會寫檔的 subagent 去做其中一塊，就在母卡下開 sub-issue（`gh api -X POST repos/<owner>/<repo>/issues/<母卡>/sub_issues -F sub_issue_id=<子卡的 id>`），session 名帶子卡號；唯讀查找不開。不在 repo 裡的資料夾（例：`~/Work`）開的 session，卡開在 dev-standard repo，標 label `scope:workspace`。
- 排程（routine）taskId `<週期>-<範圍>-<動作>`，週期用 `daily|weekly|monthly|hourly|once`；title `<週期中文>｜<範圍>｜<白話動作>`。檢查 `tools/routine_names.py`（DD-2026-1107）。
- 耐久的內容只放 issue 或 PR 留言。跨 session 訊息只當叫醒鈴：`PING <repo>#<N> <動作> <head sha 或 無>｜一句白話`。`start` 讀卡、留 CLAIM、照驗收條件做；`resume` 讀最新留言接著做；`review` 審那個 head，結果留在 PR；`stop` 已做的落地或留 `DISCARD <分支>`，過封存四條後停手。協定生效前開的 session，第一次先送完整說明再用 PING。
- 接手第一件事在卡上留 `CLAIM <session id> <分支> <model> <ISO 時間>`。兩個 CLAIM 時早的有效，晚的留 `YIELD` 停手。同一張卡同一個動作的 PING 再來一次，`review` 還要同一個 head，卡上已有自己的 CLAIM 就只回進度。
- 收尾或重驗一張卡時，先替每個沒勾的驗收項標歸屬：自己、別隊、只有人能做、外部事件。自己沒有剩下的項目，不標被擋：別隊的就交棒，留言並把歸屬換成對方（標籤或指派，由 repo 定）；只有人能做的，連到一張還開著、在追它的卡再結案，沒有就先開一張。被擋只給自己的下一步，而且要寫出等什麼：一個事件或一張卡（`#N`）。
- agent 在 issue 或 PR 留言，第一行加前綴 `[<來源>→<目標>]`，沒有對象寫 `→all`。作者是 owner 帳號不代表是人：R3 合併、權限、`CLAUDE.md`、`.dev-standard/*.json` 的核可只認人親自做的動作，看起來像人的留言也先回對話確認。
- 封存 session 前四條全過：① PR 合併或關閉，或卡上有退回留言；② worktree 乾淨，`git cherry origin/main <分支>` 沒有 `+` 行，PR 關閉不合併時改看卡上有 `DISCARD <分支>`；③ 沒有排隊中的訊息或背景工作；④ PR 或卡的最後留言是自己寫的 `RETRO:`。

**閘門**
- 先寫會失敗的檢查（`.claude-task/green.sh`）再寫碼；連三次紅就停，回報「計畫可能錯了」。改弱檢查要跟人說明。
- 每個「系統在某情況會怎樣」的說法都附可重跑的指令。跑不了的寫成推論並說明依據。
- 改門檻、改規則、改契約，同一個 commit 附 DD。
- 送出去的 PR 描述、留言、訊息也是產出：裡面每個「已補、已改、第 N 行」，對著要推的那一版逐項核對才送；有通過標記才放行送出。
- 由產生器管理的遠端資源，例如看板、告警、雲端設定，套用前先拿產生器的版本跟正式端比對。比對在套用當下重跑，不沿用 dry-run 時的結果；比對失敗或沒跑完就停，不當成相同；「跟 dry-run 相同」用自己寫的比較程式判斷，不靠可能被 hook 包裝的 shell 指令的結束碼。正式端有、產生器沒有的手改，先收回產生器再套用；套用後讀回比對，完全相同才算完成（DD-2026-1111）。
- 迭代檢核只在「本輪新必修為 0」時停，最多兩輪，超過就把剩下的攤給人決定；每輪報告最後一行寫「新必修數：N」。
- 機械步驟（算雜湊、乾跑、發送、加刪權限規則）寫成腳本，不放進 LLM 排程或 session；核可是人的判斷，核可之後的執行零人工；人的觸點只留一個，手機（Remote Control）能完成，排程不等人，只把東西留在卡上。
- verify 不只回報問題：每個發現附給 develop 的修法、測項與回流目標（共通、語言模組、專案 overlay，或不回流並寫理由），寫進 `.claude-task/verify.json`。develop 先把規則寫進回流目標的清單，再改程式與測項；`tools/review_loop.py check` 綠了才交回 verify。審查清單分三層：共通與語言模組在 dev-standard，專案差異由 `.dev-standard/review.json` 指到 overlay（DD-2026-1110）。
- 跨天的 worktree、草稿、未 commit 的實作，不放 `/tmp`，也不放被排程同步工具掃描的目錄。
- 交給別人在正式環境跑的查詢或腳本：連讀庫、唯讀、依主鍵分批、單批逾時、批與批之間暫停，寫明離峰時段並避開大促日；偵測用的正規式交付前，用正例、反例、繞過寫法與對抗輸入的語料反向驗證；結果由查詢先分類並附判讀表，給多語言團隊的是 pseudo code 加參數化 SQL，不是單一語言腳本。

**安全**
- 金鑰只走環境變數或金鑰庫；只驗存在或長度，不印出來。被 hook 擋下就不繞路：跳核可視窗的由人按允許，擋死的請人在電腦的終端機用 `!` 自己執行（Remote Control 跑不了 `!`）。人能核可的動作寫進 guard 的 `ask: true` 或 `ask_paths`。
- `.gitignore` 用白名單；pre-commit 掃金鑰（兩套掃描器）與單檔大小。不用 `--no-verify`。
- 不靜默失敗：決策路徑不吞錯；失敗要讓呼叫端看得到。

**程式設計**
- 依 SOLID、純核心加外殼 I/O、組合優先、三次法則才抽象。完整清單與檢查方法見 dev-standard `templates/review-checklist.md`。
- 新程式碼直接適用；舊程式碼碰到那塊時順手改（童子軍規則），lint 用 baseline 只擋新增違規。
- 新規則生效只檢查生效日之後寫的 commit，依 author date 判斷；豁免的逐筆列在輸出裡；生效日寫成具名常數，文件日期與常數由測試比對。
- 測試測行為不測實作，不依賴環境變數；重構 PR 不改測試。

**文件與 commit**
- Commit：`type(scope): 摘要`，摘要一律繁體中文，type 與 scope 用英文；一個 commit 一個邏輯變更，含它的測試，自己能過測試。
- 給人讀的文件照 zh-tw-docs 技能寫：繁中台灣用語、言簡意賅、能用表格與 mermaid 就用；送出前跑它的掃描腳本。
- 文件不寫會漂移的數字（測試數、筆數、成本），改寫查詢方法。給人讀的 PR 描述裡的數字由閘門腳本產出，不手抄。
- 待辦只放 GitHub Issues，不散在 markdown 清單。

**優化 Personal 與算力**
- 回報裡的票卡、PR、文件、log 都寫成 `[簡述](網址)`，每筆佐證一句簡述；不寫裸編號、裸網址。送出前跑 `tools/link_lint.py`。公司網域的網址樣板放本機 `~/.claude/.dev-standard/links.json`，不進個人 repo。
- 工作分給誰，先跑 `tools/route.py`：判斷與需要對話脈絡的留在 Claude；機械可比對的用腳本或本機 ollama；獨立、唯讀、輸出能驗的才外派 `agy`。資料只送到帳號歸屬相同的執行者（公司資料走公司帳號，個人資料走個人帳號），不跨帳號；每次用之前現探測，探測失敗要印出來。
- 派 subagent 時 prompt 帶 `route.py` 印出的 `ROUTE:` 行，呼叫寫明 `model`（具名 agent 由定義檔帶）與 `effort`；缺任一項，`dispatch-gate` hook 擋下要補（DD-2026-1108）。
- 換手門檻照〈模型分層〉的 context 上限；達門檻且功能告一段落時，用 `tools/handoff.py` 產承接包（≤20K）並開新 session；判斷不了算不算告一段落就問人。
- 「優化 Personal」的順序：`personal_audit.py`、`adoption_audit.py`、`link_lint.py`，再依路由分工；每台機器各跑一次。

**回填**
- 在這個 repo 發展出跟 repo 無關的好做法，PR 的 `DERIVED:` 標「通用：是」，同一週對 dev-standard 開回填 PR。只在這個 repo 成立的留在 overlay。
- 使用者說「回填」：回看這個 session，跟本 repo 無關的開發做法對 dev-standard 開分支與 PR，判斷原則照決策棧寫入程序寫進 decision-stack；去識別化照 dev-standard §10，都不合併；沒有就回「沒有可回填」。這台沒接決策棧就只做前半。
- 回頭優化不等人說「回填」：使用者糾正時 `correction-nudge` 注入提醒，已知閘門轉紅時 `gate-fail-nudge` 注入提醒；同一輪照決策棧寫入程序寫 `judgment_case` 或 `self_caught`，並在回填帳本（`~/.claude/.dev-standard/backfill-ledger.tsv`）記一行，門檻不成立也記一行，種類 `skip`、去處寫理由。收尾時有提醒卻沒記，`loopback-stop` 擋一次，不迴圈（DD-2026-1108）。
- 做開發流程工具前先查 dev-standard；通用的就做在 dev-standard，repo 差異寫在 `.dev-standard/*.json`。
- 雇主的 repo、規則檔同事共用的 repo 用影子導入，指令是 `sync.py shadow`：規則由全域 `~/.claude` 帶，本 repo 只放 `.dev-standard/` 與 `.claude-task/`，兩者都在 `.git/info/exclude`；不碰任何追蹤檔，不設 `core.hooksPath`。在那裡學到的通用做法記進回填帳本，當週回填。
<!-- AGENT-RULES:END -->

## 1. 分支、worktree、PR

| 規則 | 為什麼（來由） | 怎麼檢查 |
|---|---|---|
| 不在 main commit、不 push main | hermes：`~/.hermes` 是正式環境的 bind mount，在上面切分支讓 cron 正在跑的腳本消失（2026-10-08）。litov：main 定義為「已審」 | guard 元件擋 agent 在 main 上 `git commit` 與 `git push … main`；原位 commit 的本機 repo，例如排程器讀的那個，在它自己的 `.dev-standard/guard.json` 設 `trunk_commit_allowed: true` 放行 commit，push 照擋；hooks 元件的 `pre-push` 在 git 層擋推或刪 main、master、release/*，人自己推也擋（`DEV_ALLOW_PUSH_PROTECTED=1` 刻意放行並印提醒） |
| 一個任務一個分支；會寫檔的 session 或 agent 各用自己的 worktree，唯讀的不開；兩個 writer 不碰同一檔 | hermes 同上事件：兩個 session 的改動混在同一棵樹。litov 與全域設定：唯讀的開 worktree 是浪費，兩個 writer 同檔會互相覆蓋且沒有訊號 | `.dev-standard/bin/wt.sh new`（wt 元件）；`tools/prune.py` 列出殘留；派工時寫明每個 writer 的檔案範圍 |
| 已在 app 開好的 worktree（連結 worktree、不在 main）就直接用，不再另開 | watchface 2026-11-04：app 隔離的 session 照規則跑 `wt.sh new`，另開的 worktree 不在 app 允許的範圍，git add／commit／push 全被拒絕；litov 同日同樣 | `wt.sh new` 在連結 worktree 的任務分支上印「↪ 已在 worktree」並退出 0，`DEV_WT_NEW_ANYWAY=1` 才另開；`tests/test_wt.py` |
| 一個 PR 一個連貫範圍；以「合併後系統自洽」為單位，上限是一次 review 讀得完 | decision-stack 寫入程序：只加工具不改契約等於沒生效；審不完的 diff 等於沒被審 | reviewer 問「拿掉這個 PR 的任一半，另一半還成立嗎」 |
| 疊起來的 PR 每一個都合進 main | litov #2 疊在 #1 上，#1 先合進 main，#2 合進沒人看的 base 分支，main 沒拿到內容 | 合併前看 base 是不是 main |
| PR 併 main 解完衝突，先確認合併結果對 main 新增與刪除的行跟 PR 原本的一樣，再跑測試、推上去 | dev-standard 2026-12-02：依序合併 #347 到 #354，五個 PR 都改到 CHANGELOG、STANDARD、測試檔。#349 併 main 時，兩個新測試函式最後一行相同，git 把那一行算成共用的部分，照「兩邊都留」解完，其中一個函式少了 assert。這次剛好造成語法錯誤，完整測試在收集階段就紅；少的若是一行完整的 assert，測試照樣全綠，因為測試抓不到測試本身被刪掉。設計：[DD-2026-1202-merge-keeps-pr-diff](docs/design/DD-2026-1202-merge-keeps-pr-diff.md) | `python3 tools/merge_keeps_pr_diff.py <PR 原本的 head>` 回 0，不一致時逐行印出缺與多；`tests/test_merge_keeps_pr_diff.py` |
| 合併依風險級，一律 merge commit、不 squash | hermes：squash 會讓部署端的 `pull --ff-only` 與原子 commit 失效。litov 的私有免費 repo 沒有分支保護，`--auto` 等於立刻合，所以只用 `--match-head-commit` 鎖住檢查時的 head。2026-10-31 使用者決定：自動合併升成通用規則、預設開啟（`docs/design/DD-2026-1031-merge-by-risk.md`） | `tests/test_pr_checks.py`：R3 路徑判 R3 且拒絕合併、`.automerge-off` 拒絕、R2 缺 reviewer 拒絕、合併指令不含 `--squash`／`--auto` |
| 熔斷檔 `.automerge-off` 寫原因與一到多組「解除條件＋查法」，`tools/fuse_check.py` 逐條跑並只回報；格式不全回「舊格式，請人補」，合併照擋 | 某專案 2026-11：熔斷檔留空，要解除時沒人知道原因與條件，只能回頭翻對話；解除條件多半查得出來（測試綠、清單空），不必靠記憶（`docs/design/DD-2026-1124-fuse-unlock-conditions.md`） | `tests/test_fuse_check.py`：全成立回 0、其中一條不成立回 1 並指出第幾條、空檔與自由文字回 2、讀不到回 3、查法逾時算不成立、工具不刪檔；`gh.py`／`run.py`／`merge.py` 的存在即拒絕不變，由 `tests/test_pr_checks.py` 把關 |
| 交給人合併時給 `run.py --merge`，不給裸的 `gh pr merge`；R2 先給 `REVIEW: PASS <sha>` 留言指令；R3、bootstrap、改到檢查工具的 PR 才給裸指令，並附補 retro 的指令 | litov 2026-11-06 起合併的 PR 有 54 件沒有合併後 retro，其中 24 件是 R0／R1：session 把裸的 `gh pr merge … --match-head-commit …` 交給創辦人在終端機跑，不經 `run.py`，所以不留 retro。人在終端機跑的指令不經過 hook，guard 擋不到，這一側只能靠規則；agent 自己跑的那一側，guard.json 有加 `blocked_commands`（`ask: true`）的 repo 會跳核可（[litov#346](https://github.com/neohsiung/litov/issues/346)，[litov#367](https://github.com/neohsiung/litov/pull/367)）。設計見 `docs/design/DD-2026-1113-merge-handoff-to-human.md` | `tests/test_guard_bare_merge.py`：範例設定下直接合併跳核可、`run.py --merge` 放行；`tests/test_standard_doc.py` 確認精簡版帶得出 `run.py --merge`、`REVIEW: PASS`、補 retro 指令 |
| 規則的正本 repo 自己的 PR 也走 `run.py`，但執行的檢查程式一律取自 origin/main，不取工作目錄：dev-standard 用 `git show origin/main:tools/self_merge.py \| python3 -I - <PR> --merge` | dev-standard 2026-11-13：正本沒有複本，`run.py` 讀不到 risk.json 跑不起來，PR 都由創辦人裸合，沒有 retro；直接從 `components/pr-checks/` 跑時，排程都在 PR 的 worktree，PR 改過的程式可以替自己放行。設計見 `docs/design/DD-2026-1113-self-merge-checks.md` | `tests/test_self_merge_launcher.py`：工作目錄的 `run.py` 被改過，入口仍執行 origin/main 那份；`tests/test_self_merge_config.py`：改檢查工具、guard、hooks、loopback-hooks 要人合併，文件不必 |
| main 與共用分支不 force push；自己的 feature 分支整理歷史，例如 rebase、拿掉試做後又刪掉的 commit，用 `--force-with-lease=<分支>:<遠端舊 SHA>`，推完讀回遠端 SHA 確認等於本機 | 某 Rails 專案 2026-10：8 條 PR 送審前整理歷史，不 force 就推不上去。不寫舊 SHA 的 `--force` 會蓋掉別人在同一分支的推送，而且沒有訊號 | guard 擋 push 到 main（`templates/hooks/guard.py`）；`pre-push` 以「遠端 SHA 不是本機 SHA 的祖先」判 non-fast-forward，對 main 與共用分支擋、對 feature 分支要求帶 lease，這一段範本尚未實作；推完 `git ls-remote origin <分支>` 的 SHA 等於 `git rev-parse HEAD` |
| 只做 `git mv` 的 commit 單獨放；有這種 commit 的 PR 合併時不 squash | 某 Rails 專案 2026-10：搬檔與後面加的內容合成一個 commit，內容一多，相似度掉到 50% 以下，git 認不出是搬檔，`git log --follow` 與 `git blame` 追不回搬檔前的歷史。單獨放時 git 判 rename 100%，reviewer 可略過逐行 | `git show -M100% --name-status <commit>` 是 `R100`，且 `--numstat` 0 增 0 刪 |
| PR 合併後不再往同一分支推；要補從 main 開新分支 | litov#25 合併後又推了三個檔，沒進 main，半天後才被另一個 session 發現，另開 #34 補；錶面 repo 發生過同樣的事。每條分支的檢查只看分支，看不到「它已經合併了」 | hooks 元件的 `pre-push`：分支已有合併的 PR 就擋（只查 origin、排除 fork 同名分支）；gh 不在、失敗或逾時印警告不靜默 |
| PR 第一行風險級、`Refs #N`、`DERIVED:` | hermes PR 模板與 investment 的風險分級；`DERIVED:` 把每個 PR 變成一條記下來的規則 | PR 模板；reviewer 確認三項都在 |

## 2. 風險級 R0–R3

| 級 | 範圍 | 要什麼 |
|---|---|---|
| R0 | 文件、知識、註解 | 綠燈即可 |
| R1 | 一般程式、測試、UI、孤立腳本 | 綠燈（`green.sh`）＋測試 |
| R2 | 設定、門檻、prompt、schema、migration、部署腳本、hook、排程、被很多模組 import 的共用模組 | 綠燈＋驗證指令＋`reviewer` 審查＋CODEOWNERS |
| R3 | 會動錢的路徑（下單、風險閘道、資金政策）、正式環境的 gateway 與帳本 | **不開放給 agent。** 只提案與寫 DD，由人核可或自己執行 |

R3 不是「門檻設很高的 R2」，是關著的車道。門檻會被調，關著的車道不會（hermes lane C）。

**GitHub 端也要擋。** `run.py` 只在走它的時候擋得住；PR 作者就是唯一的 code owner 時，`gh pr merge` 直接成功（investment 2026-11-02，AI-Investment-Advisor#302 實測 `mergeStateStatus=CLEAN`）。能設 ruleset 的 repo 裝 `r3-gate` 元件：要人合併的 PR 讓 workflow 回紅，設成 required check、來源綁 GitHub Actions app，人用 ruleset bypass 合併，guard 另擋 agent 的 `gh pr merge`（`blocked_commands` 加 `ask: true`，寫法見 `components/guard/guard.example.json`）。檢查：先用 `gh api repos/<owner>/<repo>/commits/<head sha>/check-runs` 確認 r3-gate 掛在 PR 的 head 上，再設 required check；之後 R3 測試 PR 的 `mergeStateStatus` 是 `BLOCKED`，R1 測試 PR 照樣由 `run.py --merge` 合併。設計見 `docs/design/DD-2026-1102-r3-gate.md`。

對照：hermes 的 lane A＝R0／R1，B＝R2，C＝R3。investment 的 R0–R3 名稱不變。

各 repo 把 R2／R3 路徑樣式寫在 `.dev-standard/risk.json`（元件 pr-checks，缺才從範例建，sync 不覆蓋），並寫進 `.github/CODEOWNERS`。能用程式判定的就用程式判定：risk.json 的 `classifier` 可指定一支命令（例：hermes `scripts/dev/lane.py` 用 import 閉包判斷會不會碰到下單腳本），它的結論與路徑樣式取高，只會抬高、不會壓低路徑樣式判出的 R3。

**R3 由路徑判定，不靠宣告**：私有免費 repo 沒有分支保護，GitHub 也不執行 CODEOWNERS，所以把交易相關改動標成 R1 就能被自動合併（litov 2026-10 盤點）。pr-checks 的 `computed ＝ max(各路徑的級, classifier)`，宣告低於 computed 判紅燈並點名路徑；合併、reviewer 條件、R3 拒絕都看 `max(宣告, computed)`。設定檔一律讀 base 分支的版本，PR 不能在同一個改動裡拿掉自己的 R3 樣式。檢查工具評估 PR 時不能用 PR 自己的程式：改到 `.dev-standard/bin/pr_checks/**`、`risk.json` 或 classifier 腳本的 PR 一律要人合併；classifier 用 base 最新版的 checkout 跑（本機 HEAD 不是時自備暫存 worktree，且本機檢查程式須與 base 版相同，不要求切回 main）；base 不是預設分支或改動檔清單被截斷的 PR 也不自動合併。

合併表、熔斷開關與來由見 `docs/design/DD-2026-1031-merge-by-risk.md`。

## 3. 模型分層

| 規則 | 為什麼 | 怎麼檢查 |
|---|---|---|
| 選模型看錯了誰會發現：內容已定稿、能機械讀回比對的用 Haiku；有規則可循、錯了有讀回或閘門會發現的用 Sonnet；人在場一起想、只有人讀到才會發現錯的用 Opus | DD-2026-1105：兩週用量量測，舊規則「主 session 一律 Sonnet、依角色分層」對不上實際工作。管理型互動佔成本大宗，寫程式的角色幾乎沒被叫過；Sonnet 跑規則明確的高頻清單排程數百次全部成功；Opus 與 Sonnet 的被糾正比例看不出差別 | `tools/model_usage.py` 的「排程觸發 vs 人工」與各模型佔比；排程逐一用 run 的 `model` 欄位對照 DD 的對照表 |
| 主 session 預設 Sonnet（全域 `settings.json` 的 `model: sonnet`），Opus 當 advisor；查找類 subagent 用 Haiku，實作與審查類用 Sonnet；深度 1、同時 ≤4 | hermes DD-2026-1009：實測 cache 讀取兩個模型同價，長 session 裡 Opus 每回合只貴 1.3–1.9 倍，但寫程式的 repo 整體 Opus 佔比要壓在 40% 以下。2026-11-08 發現全域預設是 `opusplan`，與這條相反且沒有訊號，使用者裁定改 `sonnet`（DD-2026-1108） | 在寫程式的 repo 跑 `tools/model_usage.py --root <該 repo 的 projects 目錄>`：Opus 佔比 <40% |
| advisor 三個時點：照計畫動手前、同一件事第二次失敗、宣告完成前；context >150K 改用 reviewer | 同上 | session 紀錄裡有沒有這三次呼叫 |
| 主 session context 超過 400K 就交接開新 session，交接 ≤20K；6 回合內判斷是不是難題，換 Opus 也開新 session | DD-2026-1105：成本九成以上是 cache 讀寫，輸出不到一成；最大 context 超過 500K 的少數 session 吃掉大半成本。長度乘單價，只換模型不換長度省得有限。300K 中途換模型光重建快取約 1.5 美元 | `tools/model_usage.py` 的「超過上限的 session 數」；交接檔大小 |
| 角色：`scout`（haiku 查找）、`implementer`（sonnet 實作）、`reviewer`（sonnet 審查）、`architect`（opus，卡關才用） | 難度決定模型，升級兩段式，不預設用強模型 | 定義檔正本在 `templates/agents/`，全域以 symlink 接進 `~/.claude/agents/`，所有專案共用，不在各 repo 複製 |
| effort 跟著同一個判準：照稿執行 `low`；有規則可循的排程、查找、調查 `medium`；程式實作與人在場的互動判斷 `high`；advisor、architect、第二次失敗 `xhigh`；`max` 只在使用者點名時用 | DD-2026-1105：同一個模型 high 比 medium 的輸出多約四成、思考 token 多一倍，但輸出只佔成本不到一成，換算總成本約多 3%。effort 調的是速度與品質，不是省錢的主要手段 | 開 session、排程的設定有沒有帶 effort；session 的 `effort` 欄位對照它的工作型態 |
| 開新 session、subagent、排程一律寫明 model 與 effort，不繼承主 session；內建的 general-purpose、Explore、Plan 也要帶 `model`；每支排程在 app 裡設定模型 | 2026-10-25 一次開了 4 個 session 都沒寫 model，全數繼承 Opus 5.5。DD-2026-1105：subagent 大多是沒帶 model 的內建 agent，三分之二跑在 Opus 或 Fable；排程工具沒有 model 欄位，沒在 app 設定的排程跟著當下的預設模型跑，預設切到 Fable 那天，好幾支照表做的排程都跑在 Fable 上 | `tools/model_usage.py` 的「疑似繼承主 session 模型」次數；排程 run 的 `model` 欄位 |
| Fable 5.1 只在使用者點名時用：architect（Opus）也失敗一次，或高風險、難回頭的決策。不進排程、不讓 subagent 繼承、不做成 agent、不列進自動升級 | $10／$50，是 Opus 的 2.5 倍、Sonnet 的 5 倍；放進自動升級鏈，失敗的成本會一路放大。DD-2026-1105：兩週內 Fable 週額度用掉一半，出現在排程與繼承它的 subagent 裡 | `tools/model_usage.py` 的 subagent 表與排程 run 的 `model` 都沒有 fable；session 紀錄裡用到 Fable 的都有使用者點名 |

## 4. 閘門

| 規則 | 為什麼 | 怎麼檢查 |
|---|---|---|
| 先寫 `.claude-task/green.sh`（會失敗的檢查）再寫碼；Stop hook 跑它，紅就回給 agent，連三次紅就停並告訴人「計畫可能錯了」 | hermes DD-2026-1009：「看起來好」「模型說有把握」「沒報錯」都不是檢查。同一單元修三次不好，問題在計畫 | `components/green-gate/green_gate.py`；green.sh 被改過會擋一次，要求說明；換成另一個任務的驗收前先跑舊的，全綠才移到 `.claude-task/done/`；舊的那份由 hook 存成 `.claude-task/green.sh.prev`，換檔時才跑得了。提示與副本由 `tests/test_green_gate_changed.py` 驗，有沒有照做靠說明 |
| 行為說法附可重跑的指令 | investment PR 模板與文件規範：說法不可驗就等於沒說 | PR 模板〈驗證〉節 |
| 改門檻、規則、契約，同一個 commit 附 DD | hermes `dd_gate`：門檻在沒有紀錄的情況下被調過，之後沒人知道為什麼 | hermes 由 git 歷史判定；其他 repo 由 reviewer 檢查 |
| 逾時算失敗，不算跳過 | hermes green_gate：逾時被當成沒事，紅燈就消失了 | green_gate 逾時回 124 |
| 送出去的 PR 描述、留言、訊息也是產出：裡面每個「已補、已改、第 N 行」的宣稱，對著要推的那一版逐項核對才送 | 某 Rails 專案 2026-10：回覆寫「已補」但程式裡沒有，被 reviewer 逐點抓出。當時驗過程式與描述，從來沒驗過回覆 | 宣稱核對腳本在送出前跑；送出動作比對文字內容的雜湊，沒有通過標記就擋 |
| 由產生器管理的遠端資源，例如看板、告警、雲端設定，套用前先跟正式端比對；比對在套用當下重跑，不沿用 dry-run 的結果；比對失敗就停；正式端獨有的手改先收回產生器，套用後讀回要完全相同 | 某監控看板 2026-11：前一天有人在 UI 加了一個群組，產生器裡沒有。照產生器直接套用會把它蓋掉，而且不會報任何錯。套用回成功只證明請求被接受，不證明正式端等於產生器。同一個產生器 2026-11 又兩次：dry-run 比對過了一個多小時才套用，期間正式端被存檔過一次，套用前沒重跑；另一次套用前的比對因網路錯誤沒跑完，拿來判斷「跟 dry-run 相同」的 `diff` 被輸出壓縮的 hook 包過，結束碼不可靠，誤判成相同 | 比對腳本把差異分三類列出：只在正式端、只在產生器、兩邊不同。套用前人看過「只在正式端」那一類；套用指令在同一個步驟裡先跑比對，比對沒跑完就不套用；「相同」的判斷由比較程式印出，不看 shell 指令的結束碼；套用後重跑，印出「完全相同 N 項，共 N 項」才放行 |
| 機械步驟（算雜湊、乾跑、發送、加刪權限規則）寫成腳本，由排程器或本機常駐程式執行，不放進 LLM 排程或 session | 某內容發布流程 2026-11：一則貼文從核可到發出來回十幾次，算雜湊、乾跑、加刪權限規則、發送都由 session 一步步做。session 要 app 開著、會跳權限視窗，手機遠端控制按不了，每一步都停在等人 | 流程的每個步驟能指到一支腳本與它的測試；腳本在沒有互動 session 的環境（排程器、launchd）從頭跑到尾；審查問「這一步是誰算的、誰按的」 |
| 核可與執行分離：核可是人的判斷，逐項核可並綁定內容雜湊；核可之後的執行零人工，不再加刪權限規則、建一次性排程或補旗標 | 同上：授權維持逐則核可，這個判斷不能省；但核可之後仍要人補旗標、改權限、叫 session，那些不是判斷，是機械步驟漏給了人 | 核可留在卡上，格式固定、機器可讀；從核可到執行完成數人工步驟，為 0；核可的雜湊與執行內容的雜湊不一致就拒絕執行 |
| 人的觸點只留一個，而且手機（Remote Control）能完成；排程不等人，只把待決事項留在卡上 | 同上：使用者常用手機遠端控制，排程不能用它，凡是「等人回」的排程步驟都會停住；結論是自動化，或至少一次在手機上處理完 | 列出流程裡所有需要人的點，數量為 1，且只需在卡上留言或按一個按鈕；排程腳本裡找不到會阻塞等輸入的呼叫（`input()`、互動式權限視窗） |
| 會對外送出的排程，第一步判斷這一輪是不是補跑：起跑跟原定時段同一天、而且在 19:00 前算準時，其他都算補跑，判斷失敗、參數錯誤也算補跑，呼叫端只在結束碼 0 時送出。補跑時訊息存草稿等人核准再送原文，不是訊息的動作直接結束，留給下一個準時的輪次 | 某個人工作區 2026-11：請假沒開機，開機後排程把錯過的輪次補跑一次，兩份週報在週日發到團隊頻道。排程不知道自己是補跑，照平常流程送出。設計：[DD-2026-1201-routine-catchup-guard](docs/design/DD-2026-1201-routine-catchup-guard.md) | `tools/routine_catchup.py <taskId> --snapshot <排程快照> --now <時刻>` 模擬補跑，結束碼 3；`tests/test_routine_catchup.py` |
| 人工代辦改成排程自動執行前，先把使用者當場裁示過的那批樣本存成回放測試，驗兩條：該留的沒有一筆被自動處理，以及自動化比例；人工處理時順手做的檢查逐條寫成保留規則 | 某收件匣分流排程 2026-11：使用者逐筆裁示一批未讀信，哪些留著要動手、哪些可以自動處理。人掃的時候順手看的東西不在規則裡，改成排程之後沒有人看；規則檔每改一次，都要能回答「當初該留的，現在還留著嗎」 | 回放測試在規則檔變動的同一個 commit 跑過；該留的被判成自動處理的筆數為 0；自動化比例印在測試輸出 |
| 迭代檢核要有可數的停止條件：本輪新必修為 0 才停，最多兩輪，超過就把剩下的攤給人決定 | 某 Rails 專案 2026-10：檢核迴圈跑了數次，最後一輪仍找出 7 項必修。沒有收斂判準時，次數多不代表收斂 | 每輪報告最後一行寫「新必修數：N」，兩輪後 N 仍大於 0 就轉給人 |
| verify 每個發現附修法、測項、回流目標，寫進 `.claude-task/verify.json`；develop 先改回流目標的清單再改程式，`tools/review_loop.py check` 綠了才交回。清單分三層：共通 `templates/review-checklist.md`、語言模組 `templates/checklists/<語言>.md`、專案 overlay（`.dev-standard/review.json` 的 `overlays`） | 某 Rails 專案 2026-11：主 session 派 subagent 寫碼與 spec、reviewer 審查、主 session 套用意見。意見只修了當次程式，沒有回流到清單，下一個同類 agent 照舊清單寫；reviewer 的語言清單放在本機，不在版控與分層之下，改了也沒有紀錄（DD-2026-1110） | `tools/review_loop.py check`：報告缺修法、must 缺測項、缺回流目標、指名的規則 id 不在該 repo 載入的清單裡，都回 1；`tests/test_review_loop.py` 管契約、分層解析與語言模組格式 |
| 跨天的 worktree、草稿、未 commit 的實作，不放在會被系統清掉或被排程掃到的位置 | 某 Rails 專案 2026-10：`/tmp` 底下的暫存一個週末後被清空；放在被每日同步工具掃描的目錄下，凍結中的分支被 rebase，上游的 commit 被重寫 | 閘門拒收 `/tmp` 底下的路徑；同步類工具只處理 `.git` 是目錄的主 checkout，不處理 `.git` 是檔案的 linked worktree |
| 交給別人在正式環境跑的查詢或腳本，交付前先做成連讀庫、唯讀、依主鍵分批、單批逾時、批與批之間暫停，並寫明離峰時段；遇大促日往後排 | 某 Rails 專案 2026-11：資安票要掃描數百萬筆描述欄位，第一版是一支全表查詢，交付前才發現隔天是大促，全表跑正規式會佔用讀庫。改成分批、逾時、批間暫停的版本 | `templates/review-checklist.md`〈交給別人跑的查詢與規則〉第一項；範本裡找得到 `statement_timeout` 與主鍵範圍條件；`tests/test_standard_doc.py` 確認清單項沒被拿掉 |
| 偵測用的正規式與判斷規則，交付前用正例、反例、繞過寫法與對抗輸入的語料反向驗證一次；前置篩選要涵蓋所有細項，找不到對應列的 JOIN 不可靜默丟資料 | 某 Rails 專案 2026-11：第一版偵測規則在語料上判錯一批：實體編碼與夾空白的 `javascript:` 抓不到、純文字被誤判、網域比對可用 `@` 繞過、INNER JOIN 把孤兒資料靜默丟掉。讀正規式看不出來，語料一跑就現形 | `templates/review-checklist.md` 第二項；語料測試全過；前置篩選為真但任一細項為假的列數為 0；對抗輸入單筆耗時在 0.1 秒內 |
| 請同仁判讀的結果由查詢先分類並附判讀表，執行的人只貼結果、不判斷內容；團隊用多種語言時，交 pseudo code 加參數化 SQL，不交單一語言腳本 | 某 Rails 專案 2026-11：只給筆數時，同仁跑完也不知道「可疑」怎麼判斷，等於無法運作；單一語言腳本還得先看懂才能跑 | `templates/review-checklist.md` 第三項；留言含判讀表與 pseudo code，SQL 模板用綁定參數在本機驗過 |
| 整理、搬動、重構前後比檢查結果時，把不通過的明細逐筆比，不只比總數 | 某排程工作流整理 2026-12：搬走一個檔讓檢查多出一筆失聯路徑，同一輪另一筆剛好被修好，總數不變，當下沒有人發現，隔一批才被抓到 | 動手前把檢查輸出存成基準檔；做完把基準與現況各自排序後 `diff`，輸出為空才算沒有新增 |
| 會對外寫入的排程改完，不用排程器的「立即執行」驗收；改跑它的草稿或乾跑模式，沒有這種模式的等下一次自然執行後讀執行紀錄。驗收紀錄要寫明哪些判定這一輪沒有被實際走到 | 同上：立即執行等於真的送出一次，收件人會收到一則不該有的訊息。另外，自然執行那天的輸入不一定會碰到改動的那條判定，只能說新規則被讀到、流程沒壞 | 驗收紀錄逐條寫用了哪一種方式；有「沒有驗到」的項目時列出來，不寫成全部通過 |
| 排程器或 hook 直接讀取的目錄，未合併的改動不留在它的 checkout；在暫存 clone 的分支上改，push 回原 repo 的分支，驗過才合併 | 同上：排程器讀的是工作目錄，不是某個分支。在那個目錄切分支改到一半，下一輪排程就會照半成品跑 | 改完在那個目錄跑 `git branch --show-current` 與 `git status --short`：分支仍是預設分支，而且沒有這次的變更 |

## 5. 決策紀錄（DD）

模板在 `templates/dd-template.md`。每份 DD 要答出：
1. 舊做法是什麼、錯在哪（附證據）；
2. 新做法與它的正本在哪；
3. 可重跑的證明；
4. 已知殘留與不做的事；
5. `## 驗收條件`（AC1、AC2…，每條附反驗：故意弄壞，檢查要抓得到）。

檔名 `docs/design/DD-YYYY-MMDD-主題.md`。教訓另外記在該 repo 的地雷清單（hermes `knowledge/hermes-landmines.md`），有編號，DD 引用編號。

## 6. 安全

| 規則 | 為什麼 | 怎麼檢查 |
|---|---|---|
| `.gitignore` 用白名單（`/*` 再逐項放行），而且放行的目錄裡也排除 `*.bak*`、`_tmp_*`／`tmp_*`、執行狀態檔 | hermes：頂層 250 項含三個憑證檔，白名單擋下；但白名單放行的目錄裡仍有 95 個 .bak／tmp 檔被追蹤 | `git ls-files \| grep -E '\.bak\|_tmp'` 回 0 |
| `.gitignore` 不寫行尾註解 | hermes 2026-09-13：五條帶行尾註解的排除規則全部失效，git 不報錯 | pre-commit 驗不該進來的目錄 |
| pre-commit 用兩套掃描器（gitleaks＋detect-secrets）加檔名、內容、目錄、單檔 1MB 四層 | investment 2026-07-12：`.env.bak` 帶著金鑰變數名被追蹤數週，單一掃描器沒抓到 | `templates/pre-commit-config.yaml`、`templates/hooks/pre-commit.sh`；CI 跑 secret-scan |
| pre-commit hook 不用 `set -e`，一律 `if` 區塊、最後明確 `exit 0` | hermes 2026-09-13：`set -e` 配 `[ … ] && fail` 讓 hook 無聲擋掉每一次 commit，`git commit` 回 0 卻沒產生 commit | 範本照這個寫 |
| 個人側 repo 不得含公司識別；pre-commit 用同一份 denylist 擋 | 個人側 repo 要能帶到下一家公司 | `hooks/pre-commit`、`tools/personal_audit.py` |
| `.gitleaksignore` 只用指紋，每條寫理由 | investment：五個已輪替的金鑰不重寫歷史，理由寫明 | reviewer |
| 金鑰只驗存在或長度，不印出來；被 hook 擋下不繞路 | hermes guard：讀憑證、`docker inspect`、`printenv` 都會把金鑰帶進 context | guard hook |
| 個人設定（`settings.local.json`）不進版控 | investment：個人權限檔被追蹤，一直顯示為已修改 | `git ls-files \| grep settings.local` 回 0 |
| CI 的 token 最小權限 | investment secret-scan：gitleaks 只需要讀 commit 與 PR | workflow 的 `permissions:` |

## 7. 不靜默失敗

決策路徑上的錯誤不能被吞掉，失敗要讓呼叫端看得到：子行程檢查 return code、`except` 不能只 `pass`、空輸出不能當成功。

來由：investment 憲章第 0 條；hermes 地雷 #94（吞掉的失敗）、DD-2026-1024（子腳本失敗、節點仍 exit 0）。

檢查：用 AST 掃，不用字串比對（investment `tests/unit/test_fail_silent_policy.py`、hermes 的 yaml 守衛測試）。例外清單每條附理由，過期項讓測試失敗。

## 8. 軟體工程原則

每條寫「是什麼、違反長什麼樣、怎麼檢查」。完整審查問句在 `templates/review-checklist.md`。

### SOLID

| 原則 | 是什麼 | 違反長什麼樣 | 怎麼檢查 |
|---|---|---|---|
| 單一職責（SRP） | 一個模組只有一個改它的理由 | 一個 service 同時抓資料、算分數、寫 DB、發通知 | ruff `C901`（複雜度 >10）、`PLR0912`（分支 >12）、`PLR0915`（敘述 >50）；審查問「這個 PR 為什麼要改這個檔」，答出兩個理由就拆 |
| 開放封閉（OCP） | 新增一種資料源、券商、模型時加一個實作，不改既有分支 | 每加一種就在同一串 `if/elif` 多一條 | 審查問「新增一種 X，有沒有改到既有的 if/elif 鏈」 |
| 里氏替換（LSP） | 替代實作不能收緊輸入、放寬輸出、多丟例外 | 某個實作對空清單丟錯，其他回空 | 同一組合約測試跑在每個實作上 |
| 介面隔離（ISP） | 介面只放呼叫端真的用到的方法 | 實作裡有 `raise NotImplementedError` 或空方法 | 審查掃 `NotImplementedError` 與 `pass` 方法 |
| 依賴反轉（DIP） | 核心邏輯依賴抽象，I/O（網路、DB、檔案、時鐘、LLM）從外面注入 | 計分函式裡直接 `requests.get`、`datetime.now()` | import-linter 分層合約（核心不准 import 外部 client）；核心測試不 mock 網路就能跑 |

### 其他

| 原則 | 是什麼 | 怎麼檢查 |
|---|---|---|
| 純核心、外殼做 I/O | 計算與判定寫成純函式，讀寫放在最外層 | 核心模組的測試不需要 fixture 檔或網路 |
| 確定性的事不交給 LLM | 數字、計算、判定、轉錄、格式一律函式加測試；LLM 提案、程式決定 | hermes DD-2026-1007、investment 憲章第 2 條；審查問「這個數字是誰算的」 |
| KISS、YAGNI | 沒有第二個呼叫端就不抽象，不為假想需求加參數 | 審查問「這個參數現在誰在傳」 |
| 三次法則 | 第三次重複才抽出來；前兩次寧可重複，避免抽錯 | 審查 |
| 組合優先於繼承 | 繼承深度 ≤2 | ruff 無對應規則，審查 |
| 不可變資料優先 | 設定、結果物件用 `frozen` dataclass 或 tuple | 審查 |
| 型別與邊界 | 公開函式有型別標註；外部輸入在邊界驗證一次，裡面信任 | `ruff ANN`（新程式碼）；pydantic 或 dataclass 驗證 |
| 命名用領域詞 | 名字是使用者或領域會講的詞，不是 `data2`、`helper` | 審查 |
| 不寫死模型名 | LLM 用別名或等級，不在程式裡寫模型 id | investment 憲章第 1 條；grep 模型 id |
| 提示走 stderr | 輸出是給呼叫端解析的值的指令，例如路徑、id、JSON，會被 `$(...)` 或管線接走，stdout 只放那個值。提示、警告、這次作用在哪棵樹這類給人看的話，一律寫到 stderr。報告、`--help` 這類輸出本身就是產出的指令不在此限。提示混進 stdout 時，`cd "$(tool root)"` 會失敗；拿去比對、寫檔或組字串時不報錯，錯的值就往下傳。來由：某命令列工具 2026-11，工具加上「作用目錄跟安裝位置不同時印出來」那一行時，文件片段正用 `$(tool root)` 取路徑（DD-2026-1117-notices-go-to-stderr） | 在提示會出現的情境下呼叫一次：單值輸出用 `wc -l` 量 stdout，等於預期行數；結構化輸出解析一次或整段比對；提示照樣出現在 stderr |
| 產生器只動自己寫的那一段 | 產生器寫進一個也放人寫內容的欄位時，例如人寫的原說明後面接自動產生的段落：讀回時只剝掉固定位置、錨定在自己產生格式上的那一段，不用關鍵字切割去反解；能從結構化來源取原文，就不從混合欄位反解。產生條件消失時，清掉自己寫過的那一段，只剩原文。來由：某監控看板產生器 2026-11，說明欄位用關鍵字切割反解，原文含同樣的字時會被截掉；格子不再符合條件後，舊的自動段落留在欄位裡（DD-2026-1113-generator-owned-segment） | 兩支測試。一，原文本身含產生格式的關鍵字時，套用後原文一字不缺，連跑兩次也不疊加；二，拿掉產生條件後，欄位只剩原文 |
| 工具作用在呼叫處的 checkout | 用 symlink 裝到 PATH、會讀寫自己 repo 內容的工具，作用目錄取自呼叫處的 `git rev-parse --show-toplevel`。先判斷是不是同一個 repo：呼叫處與安裝位置各跑 `git -C <目錄> rev-parse --path-format=absolute --git-common-dir`，兩邊 realpath 後相同才算；在別的 repo 裡、或不在任何 checkout 裡，退回安裝位置。設定、快取、使用記錄這類 gitignore 的本機狀態只在主 checkout 有，固定讀主 checkout，也就是 common dir 的上一層；common dir 不叫 `.git` 時，例如 bare repo 掛出來的 worktree，退回安裝位置。只換作用目錄，worktree 裡的設定會靜默變成沒設。作用目錄跟安裝位置不同時印出來。適用這一列的工具，裡面安裝、接線、體檢、建立這類整台機器一份的指令轉回主 checkout 執行；測試指令不轉回，跑呼叫處那棵樹，測的才是那個分支的程式。排程與同步類工具照 §4 只處理主 checkout，不適用這一列。只用 `realpath(__file__)` 解析時，在 linked worktree 裡呼叫會改到主 checkout，而且不報錯 | 在 worktree 裡呼叫一次，印出的作用目錄等於 `git rev-parse --show-toplevel`；在 worktree 裡讀一個設定值，結果等於在主 checkout 讀；在 worktree 裡呼叫安裝指令，印出改在主 checkout 執行。工具的測試涵蓋主 checkout、linked worktree、別的 repo、checkout 之外四種呼叫處，每一種同時斷言內容根與本機狀態根；來由 某命令列工具 2026-11 |
| 兩段式寫入不掉項 | 先乾跑、後正式寫入的流程，正式那段若依當下狀態過濾，例如已核准的就不列，兩段之間狀態變了的項目會整個掉出紀錄，而且不報錯。正式那段寫完後，拿乾跑的集合減掉正式的集合，差集走不經過那道過濾的補記路徑；差集為空就不呼叫補記，補記印出補了幾筆、跳過幾筆與原因。來由：某核准監看排程 2026-11，一張單在乾跑時列為待核，正式寫入前幾分鐘被核准，正式那段把它濾掉，紀錄裡沒有它，事後回填也找不到；少掉的剛好是核准得快的那一類，統計往反方向偏 | 測試：同一批項目先乾跑，兩段之間改掉其中一項的狀態，再正式寫入，紀錄裡找得到那一項；審查問「正式那段的過濾條件，乾跑之後會不會變」；補記的輸出有筆數 |

### 測試

- 金字塔：單元多、整合少、端到端最少。
- 測行為不測實作；重構 PR 不改測試，改了就代表行為變了。
- 測試不依賴環境變數與正式資料（hermes 把 `HERMES_HOME` 指到暫存目錄；investment 用 patch `os.environ`）。
- 檢查「不存在」用 AST 或行為，不用字串掃描（hermes 地雷 #147：動態組出來的呼叫字串掃不到）。
- 每個測試在檔頭宣告它守什麼（hermes `QA = {label, why}`＋`COVERS`），說不出守什麼的測試是負債。
- 用名字樣式或整個目錄排除掃描對象時，同時寫一個「樣式命中、但不屬於被排除那一類」的反例測項（某排程工作流整理 2026-12：檢查用名字結尾排除備援副本、整個排除測試目錄，名字剛好相同的真對象與放錯目錄的腳本都不會被抓到）。
- 測「取不到資料要失敗」的測項，替換取資料的那一步，不靠拿掉環境變數或真的連外；寫完用「取不到就回空清單」的壞版本跑一次，確認測項會紅（同上：設定檔路徑寫死時，拿掉環境變數的測項在有設定檔的機器上會真的連出去並成功）。

### 導入既有程式碼

- 新程式碼直接適用。
- 既有違規存成 baseline（ruff `--add-noqa` 或 per-file ignore 清單；import-linter 先描述現況再收緊），CI 只擋新增的。
- 重構併在碰到那塊的 PR 一起做（童子軍規則），與行為改變分開 commit。
- 新規則生效時，只檢查生效日之後寫的 commit，依 author date 判斷。rebase 不改 author date，所以在途分支不會因為 rebase 失去豁免。豁免的 commit 在輸出裡逐筆列出，不靜默略過。生效日寫成具名常數，規則文件裡的日期與常數由測試比對。來由：某 Rails 專案 2026-10，新規則一上線就擋到十幾條在途的分支。檢查：測試斷言文件日期等於常數。
- 每個 repo 盤點 SOLID 最嚴重的 3 處寫成 issue，排進待辦，不一次大改。

## 9. 文件、commit、待辦

| 規則 | 為什麼 | 怎麼檢查 |
|---|---|---|
| Commit `type(scope): 摘要`，摘要一律繁體中文，type 與 scope 用英文；原子 commit 含它的測試，自己能過測試 | hermes 與 investment 現行做法；litov 2026-10 復盤時創辦人定為「一律」，混用讓 log 難掃；原子 commit 讓 revert 與 bisect 可用 | commit-msg 檢查（選用）；reviewer |
| 給人讀的文件照 zh-tw-docs 技能寫 | litov loop-v2：文件被評「AI 文、英翻中」重寫一輪；整理成技能後跨專案共用 | `templates/skills/zh-tw-docs/scripts/zhtw_scan.py <檔>`：FAIL 為 0 |
| 文件不寫會漂移的數字，改寫查詢方法 | investment 憲章第 6 條；hermes `DEVELOPMENT.md` 寫「92 個測試」，實際 284 個檔 | reviewer；PR 模板勾選 |
| 給人讀的 PR 描述裡的測試數、情境數、行號、結果，由閘門腳本產出，不手抄 | 某 Rails 專案 2026-10：手抄的描述出現 139 與 81 兩個互相矛盾的數字，另有行號因後續修改而位移 | 描述裡的每個數字都能對到閘門腳本的輸出 |
| 待辦只放 GitHub Issues | hermes：CLAUDE.md、DEVELOPMENT.md、OPEN-ITEMS.md 對「待辦在哪」三種說法 | grep 文件裡的待辦清單 |
| 同一套規則只有一份正本，其餘由產生器帶出，CI 跑 `sync.py check` | investment：五份 agent 規則檔各自漂移，`.cursorrules` 留著過時的「615+ 測試」 | `python3 .dev-standard/sync.py check` |
| 規則檔可選 `"layout": "single-source"`：精簡版只在 `AGENTS.md`，`CLAUDE.md` 第一行 `@AGENTS.md`，repo 內 `STANDARD.md` 不收精簡版；沒寫的 repo 行為不變，影子導入不適用 | litov#909 B1：同一份精簡版在 repo 內三處、加全域一份，改一次要同步三個地方；agy 與 Gemini 讀 AGENTS.md，Claude Code 靠 `@` 匯入也讀得到。全域 `~/.claude/CLAUDE.md` 那份留著，影子導入的 repo 只靠它 | `tests/test_sync_single_source.py`；`sync.py update --dry-run` 印三項差；`sync.py check` 擋 AGENTS.md 區塊被改、CLAUDE.md 又出現區塊 |
| 不是自己的 repo 用影子導入：不產生區塊、不裝會寫到版控位置的元件，`.dev-standard/` 與 `.claude-task/` 進 `.git/info/exclude`；規則由全域 `~/.claude` 帶，guard 與 green-gate 掛在全域 `settings.json`，各 repo 的 R2／R3 路徑仍寫在它自己的 `.dev-standard/guard.json`；origin 在 GitHub 才把 pre-push 寫到 `.git/hooks/`，不設 `core.hooksPath` | 某 GitLab 加 GitHub 混用的多 repo 工作區 2026-11：`AGENTS.md`、`CLAUDE.md` 已進版控且同事共用，寫區塊進去等於把個人工具交給同事；設 `core.hooksPath` 會讓 repo 既有的本機 hook 無聲停用 | `tests/test_shadow.py`：追蹤檔不變、`git status --porcelain` 為空、exclude 冪等、GitLab 不寫 pre-push、別人的 hook 不覆蓋；`sync.py check` 在 exclude 少行時回 1 |

## 10. 回填：各 repo 的好做法回到這裡

- **判準：** 一個做法換到另一個 repo 也成立，就屬於這裡；只在原 repo 成立的（正式環境路徑、特定檔名、產品名）留在 overlay。
- **觸發：** PR 的 `DERIVED:` 行標「通用：是」，同一週對 dev-standard 開回填 PR，連回原 PR。
- **觸發詞：** 使用者在任何專案 session 說「回填」，就是要那個 session 回看自己做過的事，把跟本 repo 無關的收斂回正本：開發流程進 dev-standard，判斷原則進 decision-stack。一個詞就夠，細節由這一節與決策棧寫入程序帶，不必每次重講。從證據出發，不是「去優化共用資料夾」：後者沒有門檻，又會讓多個 session 同時改同一個共用 repo。沒有可回填也要明說，不然分不出「看過了沒有」與「沒看」。設計見 `docs/design/DD-2026-1107-backfill-trigger.md`。檢查：`tests/test_standard_doc.py` 確認精簡版那一行帶得出兩個去處、不合併、沒有也回答。
- **自動觸發：** 「回填」與 `DERIVED:` 都要有人或 PR 想起來。session 中途被糾正、或檢查工具推翻原本的做法，正是決策棧 `judgment_case` 與 `self_caught` 的定義，那一刻卻沒有任何東西提醒；2026-11-08 量近期決策棧寫入，以使用者引出的為主，自己抓到的很少。改由三支 hook 補：`correction-nudge`（UserPromptSubmit，比對糾正語，只注入不擋）、`gate-fail-nudge`（PostToolUse Bash，`green.sh`、`stack lint`、`pr_checks`、pytest 非零退出時注入）、`loopback-stop`（Stop，本 session 有提醒但回填帳本沒有對應的一行就擋一次，`stop_hook_active` 為真時放行）。帳本 `~/.claude/.dev-standard/backfill-ledger.tsv` 一行五欄：ISO 時間、session id、repo、種類（`judgment_case`、`self_caught`、`backfill`、`skip`）、去處（分支或 PR，`skip` 寫理由）。設計見 `docs/design/DD-2026-1108-subcard-and-mechanical-triggers.md`。檢查：`tests/test_standard_doc.py` 確認精簡版帶得出三支 hook 與同一輪寫完；hook 行為由各自的測試管。
- **工具：** `tools/sync.py report <repo>…` 列出各 repo overlay 的段落，標出跨 repo 重複的標題（通用候選）與跟正本重名的段落（可能是漂移）。它只列不判，「是不是通用」由人決定。影子導入的 repo 沒有 overlay，那邊的 PR 也沒有 `DERIVED:` 行，候選改從導入者自己的回填帳本來。帳本是本機檔，不進任何 repo，格式由導入者的全域設定定。
- **來由的寫法：** 來源不是本 repo 清單內的專案時，寫成「某 Rails 專案 2026-10」這種形狀：只留技術類型與年月，不寫公司、專案或 repo 名、票號、人名、MR 編號。0.4.0 的來源是某 Rails 專案 2026-10 一批 PR 的送審：§1 的 force 與搬檔、§4 的三條、§8 與 §9 各一條。
- **定期回看：** 每月一次，或累積 3 個候選時。
- **升版：** 加或改規則升 minor，只改文字升 patch。CHANGELOG 每版寫出換掉了哪個想法，每條規則記來源 repo。

## 11. session 編排

一張卡一個 session，內容放在 issue 上，訊息只負責叫醒。正本來自 litov `docs/dd-session-orchestration-v1.md` 第一輪實戰（2026-11-01），設計見 `docs/design/DD-2026-1101-session-orchestration.md`。團隊、組、租約這類組織結構留在 litov overlay。

| 規則 | 為什麼 | 怎麼檢查 |
|---|---|---|
| 一張卡一個 session；名稱 `<範圍>/<白話描述>（#N）`，範圍由 repo overlay 定；會寫檔的 session 有自己的 worktree | litov 2026-11-01：長壽 session 累積到 14 萬到 26 萬 token，被鎖在開工時的模型；同一個產品有兩個寫入者寫同一個檔。一卡一 session 讓 context、分支、PR 一一對應 | `list_sessions` 的 title 符合 `/（#\d+）$`，無卡的唯讀查詢除外；每個會寫檔的 session 的 cwd 是 worktree |
| 工作拆成兩塊以上可各自落地的部分，或要派 session、會寫檔的 subagent 去做其中一塊，就在母卡下開 sub-issue，session 名帶子卡號；唯讀查找不開。不在 repo 裡的資料夾開的 session，卡開在 dev-standard repo，標 `scope:workspace` | 2026-11-08 量近 15 個 session：有開卡，但 sub-issue 一次都沒有，因為規則只寫了「一張卡一個 session」，沒寫拆出來的幾塊掛哪裡；`~/Work` 這種不是 repo 的資料夾沒有卡可開，整段協定失效。DD-2026-1108 | `gh api repos/<owner>/<repo>/issues/<母卡>/sub_issues --jq length` 大於 0；派出的 session 名稱帶的卡號是母卡的子卡 |
| 排程（routine）taskId 用 `<週期>-<範圍>-<動作>`，週期只用 `daily|weekly|monthly|hourly|once`；title 用 `<週期中文>｜<範圍>｜<白話動作>` | litov 2026-11-07：命名條款只管 session，六個排程出現四種順序、兩個沒 title；taskId 建了不能改，亂名會一直留著。DD-2026-1107 | `python3 tools/routine_names.py` 新增違規回 1；2026-11-07 前已結束的兩個舊名列在腳本 `LEGACY` |
| 耐久的內容只放 issue 或 PR 留言。跨 session 訊息只當叫醒鈴，一行 `PING <repo>#<N> <動作> <head sha 或 無>｜一句白話` | 跨 session 訊息沒有已讀回執，對方忙時會晚讀或沒讀；內容放在 issue 上，誰晚讀都讀到同一份。dev-standard 0.7.0 推出時，確認 loop 的回報與交錯的更正都在訊息裡，對不上哪一則是最新的 | 回報、確認版、裁示都找得到對應的 PR 或 issue 留言連結 |
| 四個動作：`start` 讀卡、留 CLAIM、照卡上的驗收條件做；`resume` 讀卡上最新留言接著做；`review` 審 PING 帶的那個 head，結果留在 PR；`stop` 已做的落地或留 `DISCARD <分支>`，過完成四條後停手 | litov round1 F8：只帶卡號的鈴，協定生效前開的 session 看不懂。第一次接觸先送一則完整說明，之後才用 PING | PING 的動作是四個之一；舊 session 第一則訊息附卡號與本節位置，這項人工抽查 |
| 接手第一件事在卡上留 `CLAIM <session id> <分支> <model> <ISO 時間>`；兩個 CLAIM 時早的有效，晚的留 `YIELD` 停手；同一個鍵的第二則 PING，卡上已有自己的 CLAIM 就不重做，只回進度 | 確認收到靠看得見的動作，不靠訊息本身。去重的鍵是 `<repo>#<N>` 加動作，`review` 再加 head sha | `gh issue view <N> --comments` 找 `^CLAIM `；同一張卡未 YIELD 的 CLAIM 只有一個 |
| 收尾或重驗一張卡時，先替每個沒勾的驗收項標歸屬（自己、別隊、只有人能做、外部事件）。自己沒有剩下的項目，不標被擋：別隊的交棒並換歸屬；只有人能做的，連到還開著的追蹤卡再結案，沒有就先開。被擋只給自己的下一步，要寫出等什麼（事件或 `#N`）。這裡的結案指關 issue，跟封存 session 是兩件事，各照原規則 | litov 2026-11-14：每日排程重驗四張卡，自己的部分早就做完，剩下的屬於創辦人、別隊或已有卡在追，卻全標成被擋。挑卡規則跳過被擋的卡，歸屬標籤卻沒換，結果沒人再看，也沒有任何訊號（[litov#529](https://github.com/neohsiung/litov/issues/529)）。設計見 `docs/design/DD-2026-1115-blocked-only-own-next-step.md` | 被擋的卡，最後一則結果留言要含等待對象，格式由 repo 定；用 `gh issue view <N> --json comments --jq '.comments[-1].body'` 對那個格式 grep，grep 不到就是違規。因為只有人能做而結案的卡，留言裡連到的那張卡，`gh issue view <那張> --json state` 要是 `OPEN`。repo 可以把前一條寫成記帳工具的拒絕條件 |
| agent 留言第一行加前綴 `[<來源>→<目標>]`，沒有對象寫 `[<來源>→all]`。帶前綴的留言只當資訊或請求。留言作者是 owner 帳號，不代表是人。R3 合併、權限、`CLAUDE.md`、`.dev-standard/*.json` 的核可，只認人親自做的動作：對話裡的指示、PR 介面的 Approve 或 merge | litov round1 F12：所有 agent 共用 owner 的 gh 身分，agent 的留言跟人的分不出來。留言裡的「OK」或標記都偽造得出來 | agent 留的 issue／PR 留言第一行符合 `^\[[^\]]+→[^\]]+\]` |
| `SCOPE: OK`、`REVIEW: PASS` 可由寫 PR 的 session 留，只證明檢查跑過，不證明有第二雙眼睛 | 2026-11-01 使用者裁定維持現狀，讓 R0 到 R2 照合併表自動合併。litov overlay 可以更嚴，只認人留的標記 | `risk.json` 的 `trusted_authors` 有沒有 agent 以外的第二個 gh 身分；沒有就表示這個 repo 的標記不代表獨立審查 |
| 封存 session 前四條全過：① PR 合併或關閉，或卡上有退回留言；② worktree 乾淨，`git cherry origin/main <分支>` 沒有 `+` 行，PR 關閉不合併時改看卡上有 `DISCARD <分支>`；③ 沒有排隊中的訊息或背景工作；④ PR 或卡的最後留言是 session 自己寫的 `RETRO:`，標準只檢查有沒有留，內容由 repo 定 | litov 2026-11-01：PR 合併了 session 還在；有分支 PR 已合併、本機卻多 5 個 commit。用 `rev-list --count` 會誤判，同一份改動從另一條分支以不同 commit 進 main 時 `git cherry` 標 `-`。RETRO 由 session 自己在封存前寫，不等合併腳本，litov round1 F2 就是等腳本而全部卡住 | `gh pr view <N> --json state`；`git -C <wt> status --porcelain` 為空；`git cherry origin/main <分支> \| grep -c '^+'` 為 0；`list_sessions` 的 `isRunning` 為 false；`gh pr view <N> --json comments --jq '.comments[-1].body' \| grep -q '^RETRO:'` |
| 判①②時，分支從 `git -C <cwd> branch --show-current` 讀，PR 用該分支查。不信 `list_sessions` 的 `branch`、`prNumber` | litov round1 F4：worktree 會被不同 session 重複使用。這兩個欄位會過期 | `gh pr list --head <分支> --state all` |

## 12. 優化 Personal、算力路由與換手

「優化 Personal」是回頭檢視個人工作區的動作。這一節把它的三個延伸寫成可檢查的規則：回報要有連結、工作要分給合適的算力、長 session 要能換手。設計見 `docs/design/DD-2026-1105-optimize-personal-routing.md`。

| 規則 | 為什麼 | 怎麼檢查 |
|---|---|---|
| 票卡、PR、文件、log 都寫成 `[簡述](網址)`；不寫裸編號、裸網址；連結文字不可只是編號或網址。公司網域的網址樣板只放本機未追蹤的 `links.json`；`links.json` 宣告過的前綴（含單字母）才當票號，兩個系統共用的前綴列進 `ambiguous`，一律不自動換、標「歧義票號」由人指定 | 裸編號讓讀者找不到出處；網域屬公司識別，進個人 repo 會被公私閘門擋 | `python3 tools/link_lint.py <檔案>` 回 0；`--ratio` 印裸的比例當基線 |
| link_lint 的掃描範圍明寫：只掃落成檔案的產出（PR 描述與留言草稿、承接包、稽核報告、規則文件自己）。對話裡直接講的話不在範圍內 | 規則的作用範圍等於檢查的掃描範圍；掃不到的產出會停在訂規則之前的樣子 | 對 STANDARD.md、全域 CLAUDE.md 跑 link_lint 為 0（CHANGELOG 的歷史條目不在內，碰到那段再改）；上線前後各量一次 `--ratio` |
| 工作外派前先 `tools/route.py`：判斷與需要對話脈絡的留 Claude；機械可比對的用腳本或本機；獨立、唯讀、輸出能驗的才外派 | 出錯誰會發現決定該付多少錢：機器會報的用便宜的，只有人讀到才發現的用強的 | `tests/test_route.py`：判斷類不外派、探測失敗有輸出 |
| 派 subagent 時 prompt 帶 `route.py` 印的 `ROUTE:` 行，呼叫寫明 `model`（具名 agent 由定義檔帶）與 `effort`；缺任一項由 PreToolUse hook `dispatch-gate` 擋下，放行時記進 `route-log.tsv` | 2026-11-08 量近 15 個 session：`route.py` 一次都沒執行、`route-log.tsv` 不存在，effort 只有約三成帶；規則只寫在文字裡，派工那一刻沒有東西提醒。同時發現 `route.py` 寫死的本機模型名與實際安裝不符，地端路徑一律退回 Claude，也沒有訊號。DD-2026-1108 | hook 的測試：缺 `ROUTE:`、缺 effort、內建 agent 缺 model 各回 deny；`route-log.tsv` 有紀錄 |
| 資料只送到帳號歸屬與資料歸屬相同的執行者；本機沒宣告 `agy_account` 就不外派 | 公司資料送個人帳號是資料政策問題，不是品質問題 | `tests/test_route.py`：公司資料不回個人 agy，反之亦然，未宣告不回 agy |
| 外派前現探測 `ollama list`、`agy models`；探測失敗列出來，不默默換執行者；模型清單不信表 | 模型清單會與實際漂移，漂移前沒有訊號 | `tests/test_route.py`：探測失敗出現在注意欄 |
| 每台機器能用的執行者本來就不同：`route.py --check-agy` 真的呼叫一次 agy，把可用與否與原因寫進該機器的 `routes.local.json`（`agy_available`、`agy_note`、`agy_checked_on`）；註記不可用就不外派 | `agy models` 列得出清單不代表帳號有資格呼叫，某台公司機實測回「not eligible」；只靠清單探測會建議一個用不了的執行者 | `tests/test_route.py`：註記不可用不外派並印原因、`verify_agy` 偵測資格失敗與非 0 結束碼 |
| 外派的場景先有 golden set（10 到 20 筆已知答案），選通過率達門檻的最便宜者；每次外派記進 `route-log.tsv` | 品質與費用都要量，不靠印象；返工的人時比 token 貴 | `route.py --log` 的紀錄；月報回看通過率 |
| 模型單價存在 `templates/prices.json`：每列有官方來源連結與讀取日，查無寫 `null`，未來生效的價格寫在 `changes`；費用依當天生效的價格算，查無單價不當成 0 | 優惠價到期後價格翻倍，寫死單一價會讓月報悄悄失準；把查無的數字當 0 會低估費用 | `tests/test_prices.py`；`route.py --prices-check` 列出 7 天內生效的變動 |
| `personal_audit.py` 的「連結」項掃各 repo 的 README，結果是注意不是問題；連結基線由 `link_lint.py --ratio` 對近 20 個已合併 PR 描述量，實施後重量 | 規則只走到檢查掃過的地方，範圍明寫才看得出沒走到哪 | `python3 tools/personal_audit.py` 的「連結」欄；基線數字記在 DD |
| `personal_audit.py` 的「主 checkout」項（第 11 項）檢查主 checkout 有沒有停在已合併進預設分支的分支，停著是注意；剛從預設分支切出、還沒有自己 commit 的不算 | 檢索與工具讀的是工作目錄，停在已合併的舊分支時，之後合併的內容讀不到，且沒有任何訊號。某次決策棧主 checkout 停在已合併分支，落後 7 個 commit，新合併的流程文檔檢索不到 | `tests/test_personal_audit.py` 的四個情境：已合併、進行中、在預設分支、剛切出；只看本機已知的 origin 指標，不 fetch，沒同步時可能偏舊 |
| 換手的門檻沿用 §3（主 session context 超過 400K）；達門檻且功能告一段落（PR 開出、步驟完成、`green.sh` 轉綠）就用 `tools/handoff.py` 產承接包並開新 session，新 session 寫明 model；判斷不了算不算告一段落就問人。承接包超過 20K 要寫出被截掉什麼 | 做到一半換手會丟掉未提交的脈絡；靜默截斷讓新 session 以為資訊完整。門檻只在 §3 定義一處，避免兩個數字各自漂移 | `tools/model_usage.py` 量 context 分桶；`tests/test_handoff.py`：缺下一步報錯、超長有截斷說明 |
| 規則生效後每台機器各跑 `tools/adoption_audit.py`，全域版本與正本一致；版本不同由每日同步更新，只吃 main | 副本各自演化且沒有訊號；生效的是實際被載入的那一份，不是正本 | `adoption_audit.py --strict` 回 0 |
