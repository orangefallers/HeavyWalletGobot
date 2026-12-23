# Heavy Wallet

[遊戲規格 v2.1](docs/GAME_SPEC.md) · [四關路線圖](docs/STAGE_MAPS.svg)

Phase 1 提供 Godot 4.8 純 GDScript 核心。主場景已接入選單、四關地圖、付款及結算。

- core/stages.gd 定義四關面額、基本定價與依攤位編號排列的商品。
- core/questions.gd 產生基本價格及困難算式，用 user://heavy_wallet_questions.cfg 保存三局識別碼。
- core/cash.gd 使用最少貨幣數量表，處理開局、找零與分數。錢包、付款及找零皆用整數面額對應數量，沒有的鍵視為零。
- core/round.gd 管理單局狀態。介面只讀取 wallet 和 stalls，不直接修改庫存。

## 串接順序

1. 每次正式進入新地圖呼叫 start(關卡 1～4, 是否困難)，回傳 OK 才顯示攤位。困難模式此時寫入歷史，預覽題目時只用 generate。生成最多重試 128 次，失敗回傳 ERR_CANT_CREATE。
2. 以 stalls 的索引 0～19 對應圖上的 01～20，介面顯示 product 與 label。付款視窗可操作時呼叫 open_payment(index)。
3. 每幀呼叫 advance(delta)，暫停期間設定 paused。付款區獨立保留已選數量，按清空只清掉選擇，按取消呼叫 cancel() 並清除選擇。
4. confirm(offer) 回傳空字典表示未成交。成功時讀取 change、points 與 bonus。completed 等於 20 即通關，remaining 歸零則失敗。獎勵已計入 score。
5. tests/phase1.gd 為獨立 SceneTree 驗收腳本，使用記憶體內的困難題目紀錄，不寫玩家歷史。

## Phase 2 選單

主場景以 1280 × 720 呈現。ui/menu.gd 負責切換畫面，首次詢問、選關、設定及排行榜各自管理畫面狀態。ui/profile.gd 將設定、提示、教學完成、解鎖和排名分開保存。音效與音樂播放元件分別指定 effects、music 匯流排。

- 四關共用 Gameplay 場景。選關、重試、下一關皆經過關卡解鎖檢查，正式進入困難模式時更新出題歷史。
- 未連接 tutorial_started 時，使用五頁圖文預覽。正式互動教學完成後才呼叫 finish_tutorial。離開預覽不會寫入完成紀錄。
- 正式通關時由 gameplay.gd 呼叫一次 profile.record_clear，結算畫面只讀取排名。
- 選單內附 Google Fonts 的 Noto Sans TC，授權見 assets/fonts/OFL.txt。像素字體、配樂及正式遊戲美術留待後續階段。

## Phase 3 寧夏夜市

- world/lanes.gd 依 STAGE_MAPS.svg 排列 20 個攤位及停靠點。道路以 AStar2D 表示，兩條縱街在北端、中央與南口相連。移動途中換攤會在腳下的道路暫時插入起點。
- world/market.gd 處理左鍵選攤、拖曳空白地面、鏡頭邊界、回到人物及每秒 240 px 的移動。world/market_art.gd 繪製街道與攤位，world/walker.gd 繪製四方向人物。攤位索引從 0 起算，圖面編號從 01 起算。
- 正式進入第一關時建立一次 session。點攤後跟隨人物，抵達才發出 arrived(index)。商品視窗顯示該局標價，按 × 可取消並回到地圖。
- Esc、P 或暫停按鈕可開啟選單，切換視窗自動暫停。重開會重新抽價。主動放棄不列入排行榜。

## Phase 3.5 目錄與畫面生命週期

| 路徑 | 職責 |
|---|---|
| docs/ | 規格與配置圖。用 .gdignore 隔離開發文件，圖檔匯入設定保留供追溯。 |
| assets/fonts/ | 字型、匯入參數與 OFL 授權。後續角色、商品、音樂等素材依類型放入 assets/。 |
| scenes/main.tscn、ui/menu.gd | 維持主場景入口，管理共用資料、音訊與頁面切換。 |
| scenes/menu/ | main_menu、stage_select、settings、leaderboard 四個畫面。 |
| scenes/tutorial/ | guide 教學預覽。 |
| scenes/game/ | gameplay 組合地圖與 hud，抵達時掛載 payment，暫停時加上 pause_menu。 |
| ui/ | 與子場景同名的控制腳本。view.gd 提供共用按鈕、面板及文字樣式。 |

主場景將同一份 profile 注入各頁，子場景以訊號通知切換。主選單和暫停共用 settings。介面元件仍由腳本建立，場景檔負責掛載與分層。

## Phase 4 付款、計時與結算

- 第一關基本及困難模式接入完整交易流程。點擊錢包或拖入付款區，每次選一張或一枚。點上方貨幣收回，清空只撤銷選擇。金額不足不能確認。商品圖使用程式繪製的像素圖示。
- ui/payment.gd 管理淡入、付款、找零、得分、淡出和逾時。ui/tender.gd 處理手勢與庫存顯示。offer 是暫存選擇，只有 round.confirm 成功時才修改庫存及攤位狀態。
- 付款視窗淡入 0.2 秒後開始倒數，依單調時鐘推進 round.advance。確認、暫停、取消前同步尚未計入的時間。不要在其他節點重複推進回合。暫停保留選擇並凍結動畫，取消不退回已用時間。
- 成交後依面額顯示找零動畫，得分明細持續 1.5 秒，可點擊略過。HUD 更新後，同一攤不可重購。最後一筆成交立即記錄通關並解鎖，分數已包含剩餘時間獎勵。
- ui/result.gd 顯示交易累計、時間獎勵、總分與最高分。失敗不上榜。重試沿用難度重新抽價，重新選關先回難易度。下一關沿用難度，第四關通關後顯示全關完成。

## Phase 5 四關地圖

| 場景 | 起點與動線 | 商品配置 |
|---|---|---|
| 寧夏夜市 | 南口牌樓，兩條縱街與三條橫巷 | 東西各 10 攤 |
| 台北商圈 | 捷運出口，中央大道與兩側騎樓 | 每條購物街 5 攤，南北共 4 排 |
| 日本商店街 | 西岸南側鳥居，僅可經朱橋、木橋換岸 | 每岸兩排，各 10 攤 |
| 數位世界 | 中央傳送台，十字通道與外環，全程步行 | 每區 5 攤 |

world/lanes.gd 統一管理地圖邊界、人物起點、道路、停靠點及面向。道路圖上的商品編號從 1 起算，對應回合 stalls 的索引為編號減一。路口旁的店面與停靠點在實際座標中稍作偏移，保留通道空間。

world/market_art.gd 依關卡繪製街區與攤位。第一關使用 ui/snack_icon.gd，第二至第四關使用 ui/product_icon.gd。地圖與付款視窗共用程式繪製的像素圖示，正式 PNG 美術及音樂留給後續階段。

各關都使用 core/stages.gd 的面額與商品。第一關通關後，另一難度也能玩第二關。各難度的分數只寫入該關對應榜單。互動教學仍為後續階段。
