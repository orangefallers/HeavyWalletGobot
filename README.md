# Heavy Wallet

[遊戲規格 v2.4](docs/GAME_SPEC.md) · [四關路線圖](docs/STAGE_MAPS.svg)

Phase 1 提供 Godot 4.8 純 GDScript 核心。主場景已接入選單、四關地圖、付款及結算。

- core/stages.gd 定義四關面額、基本定價與依攤位編號排列的商品。
- core/questions.gd 產生基本價格及困難算式，用 user://heavy_wallet_questions.cfg 保存三局識別碼。
- core/cash.gd 使用最少貨幣數量表處理開局與找零。地圖標紅與多餘重量扣分共用 consolidation，僅計算可直接合併成單一面額的組合。錢包、付款及找零皆用整數面額對應數量，沒有的鍵視為零。
- core/round.gd 管理單局狀態。介面只讀取 wallet 和 stalls，不直接修改庫存。

## Web 訪客模式

主選單按「開始遊戲」後可填暱稱，留空直接以訪客遊玩。中文每字 3 格，英數每字 1 格，共 30 格。ui/guest_entry.gd 與 ui/profile.gd 共用 core/player_name.gd 驗證。上次確認值存入 player/nickname，本機榜每筆保存當局 nickname，舊紀錄顯示「本機玩家」。所有訪客共用既有本機進度。Google 登入與世界榜尚未接入。

## 串接順序

1. 每次正式進入新地圖呼叫 start(關卡 1～4, 是否困難)，回傳 OK 才顯示攤位。困難模式此時寫入歷史，預覽題目時只用 generate。生成最多重試 128 次，失敗回傳 ERR_CANT_CREATE。
2. 以 stalls 的索引 0～19 對應圖上的 01～20，介面顯示 product 與 label。付款視窗可操作時呼叫 open_payment(index)。
3. 每幀呼叫 advance(delta)，暫停期間設定 paused。付款區獨立保留已選數量，按清空只清掉選擇，按取消呼叫 cancel() 並清除選擇。
4. confirm(offer) 回傳空字典表示未成交。成功時讀取 change、points、grade、combo 與時間獎勵 bonus。completed 等於 20 即通關，remaining 歸零則失敗。獎勵已計入 score。
5. tests/phase1.gd 為獨立 SceneTree 驗收腳本，使用記憶體內的困難題目紀錄，不寫玩家歷史。

## Phase 2 選單

主場景以 1920 × 1080 為基準。介面沿用 1280 × 720 邏輯座標，在根節點放大 1.5 倍。地圖單獨縮放至 0.8 倍，在上下欄間顯示 1600 × 720 世界單位。視窗依 16:9 等比例縮放。ui/menu.gd 負責切換畫面，首次詢問、選關、設定及排行榜各自管理畫面狀態。ui/profile.gd 將設定、提示、教學完成、解鎖和排名分開保存。音效與音樂播放元件分別指定 effects、music 匯流排。

- 四關共用 Gameplay 場景。選關、重試、下一關皆經過關卡解鎖檢查，正式進入困難模式時更新出題歷史。
- 首次確認訪客暱稱後詢問是否教學，主選單可隨時重練。
- 正式通關時由 gameplay.gd 呼叫一次 profile.record_clear，結算畫面只讀取排名。
- 選單內附 Google Fonts 的 Noto Sans TC，授權見 assets/fonts/OFL.txt。

語言預設繁體中文。主選單與暫停選單的設定頁可切換 English，偏好存在 settings/language。core/english.gd 以繁中原文為鍵，使用 Godot TranslationServer 提供英文翻譯。新增帶參數的文字時，先翻譯再代入數值，暫停時仍存在的動態標籤可用 View 的 formatted_line。

## Phase 3 寧夏夜市

- world/lanes.gd 依 STAGE_MAPS.svg 排列 20 個攤位及停靠點。道路以 AStar2D 表示，兩條縱街在北端、中央與南口相連。移動途中換攤會在腳下的道路暫時插入起點。
- world/market.gd 處理左鍵選攤、拖曳空白地面、鏡頭邊界、回到人物及每秒 360 世界單位 的移動。world/market_art.gd 繪製街道與攤位，world/walker.gd 繪製四方向人物。攤位索引從 0 起算，圖面編號從 01 起算。
- 正式進入第一關時建立一次 session。點攤後跟隨人物，抵達才發出 arrived(index)。商品視窗顯示該局標價，按 × 可取消並回到地圖。
- Esc、P 或暫停按鈕可開啟選單，切換視窗自動暫停。重開會重新抽價。主動放棄不列入排行榜。

## Phase 3.5 目錄與畫面生命週期

| 路徑 | 職責 |
|---|---|
| docs/ | 規格與配置圖。用 .gdignore 隔離開發文件，圖檔匯入設定保留供追溯。 |
| assets/fonts/ | 字型、匯入參數與 OFL 授權。角色、商品、音樂等素材依類型放入 assets/。 |
| scenes/main.tscn、ui/menu.gd | 維持主場景入口，管理共用資料、音訊與頁面切換。 |
| scenes/menu/ | main_menu、stage_select、settings、leaderboard 四個畫面。 |
| scenes/tutorial/ | guide 互動教學及 guide_payment 練習付款視窗。 |
| scenes/game/ | gameplay 組合地圖與 hud，抵達時掛載 payment，暫停時加上 pause_menu。 |
| ui/ | 與子場景同名的控制腳本。view.gd 提供共用按鈕、面板及文字樣式。 |

主場景將同一份 profile 注入各頁，子場景以訊號通知切換。主選單和暫停共用 settings。介面元件仍由腳本建立，場景檔負責掛載與分層。

## Phase 4 付款、計時與結算

- 第一關基本及困難模式接入完整交易流程。點擊錢包或拖入付款區，每次選一張或一枚。點上方貨幣收回，清空只撤銷選擇。金額不足不能確認。商品圖沿用地圖的像素圖集。
- ui/payment.gd 管理淡入、付款、找零、得分、淡出和逾時。ui/tender.gd 處理手勢與庫存顯示。offer 是暫存選擇，只有 round.confirm 成功時才修改庫存及攤位狀態。
- 付款視窗淡入 0.2 秒後開始倒數，依單調時鐘推進 round.advance。確認、暫停、取消前同步尚未計入的時間。不要在其他節點重複推進回合。暫停保留選擇並凍結動畫，取消不退回已用時間。
- 單筆與累計分數可為零或負數。負分仍可通關、解鎖及上榜。
- 成交後依面額顯示找零動畫，得分明細持續 1.5 秒，可點擊略過。HUD 更新後，同一攤不可重購。最後一筆成交立即記錄通關並解鎖，分數已包含剩餘時間、Combo 與全完美獎勵。
- core/payment_rating.gd 以付款前重量和成交後餘額的最輕重量計算最佳策略分，所有同分最佳付法都是 S。只顯示評價，不提供答案或分差。
- 同一段連續 n 筆 S 累積 n × (n − 1) 分。通關才發放各段總和，20 筆全 S 額外加 120，最高共 500 分。transactions 只計交易，score 含通關獎勵。
- ui/result.gd 顯示評價分布、最高連擊、交易累計、時間獎勵、通關加成、總分與最高分。失敗不上榜。重試沿用難度重新抽價，重新選關先回難易度。下一關沿用難度，第四關通關後顯示全關完成。

## Phase 5 四關地圖

| 場景 | 起點與動線 | 商品配置 |
|---|---|---|
| 寧夏夜市 | 南口牌樓，兩條縱街與三條橫巷 | 東西各 10 攤 |
| 台北商圈 | 捷運出口，中央大道與兩側騎樓 | 每條購物街 5 攤，南北共 4 排 |
| 日本商店街 | 西岸南側鳥居，僅可經朱橋、木橋換岸 | 每岸兩排，各 10 攤 |
| 數位世界 | 中央傳送台，十字通道與外環，全程步行 | 每區 5 攤 |

world/lanes.gd 統一管理地圖邊界、人物起點、道路、停靠點及面向。道路圖上的商品編號從 1 起算，對應回合 stalls 的索引為編號減一。路口旁的店面與停靠點在實際座標中稍作偏移，保留通道空間。

world/market_art.gd 依關卡繪製街區與攤位。第一關使用 ui/snack_icon.gd，第二至第四關使用 ui/product_icon.gd。地圖與付款視窗共用 PNG 圖集。

各關都使用 core/stages.gd 的面額與商品。基本四關全部通關後才可選困難，沿用既有基本榜單判定。各難度的分數只寫入該關對應榜單。

## Phase 6 互動教學與本機紀錄

練習地圖使用幸福地瓜球、蜜酥雞排和福氣滿滿雞。沿用正式付款元件、第一關貨幣和計分方式，不啟動倒數。點右上角「離開教學」會捨棄當次練習，付款視窗的「×」僅取消這筆交易。

1. 從 1005 元開始，點擊第一攤，跟隨高亮和箭頭練習放入與收回 5 元。
2. 試付 1000 元的結果為 95 分。這筆只顯示收據，不改錢包、得分或攤位。
3. 以 1005 元成交，得 100 分，實際餘額 980 元。比較卡可查看計分方式。接著用第一關的圖例說明五張百元鈔的多餘重量，以及多付又找回 10 元的重複付款扣分。
4. 蜜酥雞排可自由付款。精準支付 80 元示範 112 分，其他有效付法也可繼續，保留實際找零，餘額 900 元。
5. 手動付清最後一攤，購滿三攤且餘額為零才儲存完成狀態。從首次詢問進入時，完成卡停留 6 秒後自動進入難易度選擇，可提前點擊。主選單重練可選返回或繼續。

core/practice.gd 管理獨立練習狀態，ui/guide_payment.gd 繼承正式付款介面，ui/guide_focus.gd 繪製提示。關閉地圖標價時仍可依攤名操作。

本機存檔沿用 user://heavy_wallet_profile.cfg。首次詢問選擇只標記 tutorial/asked，完成才寫入 tutorial/finished。主選單首次主動完成同時處理兩個旗標。重練中途退出不撤銷已完成紀錄。練習不更新解鎖、排行榜或 user://heavy_wallet_questions.cfg。正式遊戲的語言、三個開關、進度及排行榜由 Profile 儲存。新版 ranks_combo 與舊版 ranks 分開排行，舊成績可查閱並保留解鎖效力。

## Phase 7 像素美術、動畫與聲音

- assets/pixel/goods1–4.png 依 core/stages.gd 商品順序由左至右、由上至下排列，每列 5 格，每格 64 × 64。地圖圖示使用 40 × 40 世界單位，付款商品圖使用 80 × 80 介面單位。walker.png 每格 32 × 48，依序為下、上、左、右各四格。tiles.png 每關各一格 32 × 32 路面。
- 介面採用 [Fusion Pixel Font 12px 繁中](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10)，缺字回退至 Noto Sans TC。相關授權位於 assets/fonts/fusion/OFL.txt 和 LICENSES 目錄。
- GameAudio 在讀取設定後等待第一次按鍵、滑鼠或觸控操作。主選單和教學沿用寧夏夜市主題，進入各關後切換循環曲目，結算保留該關配樂。音樂與音效可分別關閉。
- assets/audio 收錄 AI 生成後剪輯的四首 Ogg Vorbis 配樂及十種音效。付款最後十秒每秒提示一次。收付款、找零、得分及結算仍有獨立視覺回饋。

## Phase 8 回歸驗收

tests/phase1.gd 保留核心規則案例。tests/phase8.gd 以固定亂數種子驗收四關路線、雙難度完整交易、出題歷史、教學、設定與排行榜。tests/consolidation.gd 驗證四關進位、地圖標紅與扣分。三者都是獨立 SceneTree 腳本。執行方式與互動驗收項目見[驗收清單](docs/ACCEPTANCE.md)。

## Phase 9 網頁發行

[開啟 Heavy Wallet](https://orangefallers.github.io/HeavyWalletGobot/) · [查看部署紀錄](https://github.com/orangefallers/HeavyWalletGobot/actions/workflows/pages.yml)

推送 main 或在 Actions 的 Publish Heavy Wallet 選擇 main 手動執行。建置會驗證 Godot 4.8 官方下載檔，匯入資源，以單執行緒 Web 範本匯出，檢查主要檔案後只發布 exports/web 目錄。Pages 使用 GitHub Actions 作為來源。可比對線上 version.txt 和 Git 提交編號確認版本。

本機安裝 Godot 4.8 和 Web 範本後，在專案根目錄執行以下命令。godot 可替換為本機執行檔路徑。

```sh
mkdir -p exports/web
godot --headless --import
godot --headless --export-release Web exports/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory exports/web
```

瀏覽器開啟 http://127.0.0.1:8000/ 。本機預覽和 GitHub Pages 分別儲存進度。匯出產物已由 .gitignore 排除。
