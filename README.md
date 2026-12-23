# Heavy Wallet

[遊戲規格 v2.1](GAME_SPEC.md) · [四關路線圖](STAGE_MAPS.svg)

Phase 1 提供 Godot 4.8 純 GDScript 核心。主場景仍是標題畫面。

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
