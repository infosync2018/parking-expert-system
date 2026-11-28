# 停車場專家系統

以 GitHub Pages 託管前端，並使用 Supabase 提供雲端 PostgreSQL 資料庫與帳號登入。

## 網站
https://infosync2018.github.io/parking-expert-system/

## 雲端資料庫初次設定
請依照 [Supabase 設定指南](SUPABASE_SETUP.md) 操作：

1. 建立 Supabase 專案。
2. 在 SQL Editor 執行 `supabase-schema.sql`。
3. 在 Supabase Authentication → Users 建立管理員 Email 與密碼。
4. 開啟網站，在登入頁輸入 Project URL、anon / publishable key、管理員 Email 與密碼。

## 目前已接入的功能
- Supabase Auth 管理員登入。
- 從雲端資料庫讀取 120 個車位與車位狀態。
- 讀取進出場紀錄、今日進場數與今日收款金額。
- 車輛進場登記：車牌、車位、車種。
- 車輛離場：自動依費率計算費用、更新車位並建立付款紀錄。
- 車位、車輛、進出場、付款及費率資料表。
- 使用 Row Level Security (RLS) 限制未登入使用者存取資料。

## 重要安全事項
- 網站只使用 Supabase anon / publishable key；**不可使用 service_role / secret key**。
- 首次登入前必須先執行 SQL 初始化。
- 目前為單一停車場第一階段權限模型：任何已登入帳號可管理此專案資料。正式營運前應增加場站隔離、角色權限、稽核紀錄與備份。
- 初始費率為每小時 NT$30、每日上限 NT$300，請依實際營運規則修改 `pricing_rules`。
- 本系統尚未連接實體車牌辨識攝影機、柵欄機、支付金流或離線備援。
