# Supabase 雲端資料庫設定

本專案前端託管於 GitHub Pages，資料庫與登入由 Supabase 提供。

## 1. 建立 Supabase 專案
1. 前往 https://supabase.com/ 建立帳號與新專案。
2. 在 Project Settings → API 取得 **Project URL** 與 **anon / publishable key**。
3. 不要將 service_role / secret key 放進網站、GitHub 或任何前端程式。

## 2. 建立資料表與安全政策
1. 開啟 Supabase → SQL Editor → New query。
2. 複製本 Repository 的 `supabase-schema.sql` 全文並執行。
3. SQL 會建立車位、車輛、進出場、付款、費率資料表，並初始化 120 個車位。

## 3. 建立管理員登入帳號
1. Supabase → Authentication → Users → Add user。
2. 建立管理員 Email 與密碼（可選擇 Confirm user）。
3. 網站使用此帳號登入；原本展示版 admin / 123456 不再作為正式登入帳密。

## 4. 開啟網站並連線
1. 開啟 https://infosync2018.github.io/parking-expert-system/
2. 在登入頁輸入 Project URL、anon / publishable key、管理員 Email、密碼。
3. 按「連線並登入」。Project URL 與 anon key 只保存在目前瀏覽器 localStorage；密碼不會保存。

## 重要安全說明
- anon / publishable key 本來就是前端使用的公開識別碼，安全性必須由 RLS 政策保護。
- 絕不可使用 service_role / secret key 作為網站設定。
- 目前 SQL 的 RLS 政策是單一停車場第一階段：任何已登入帳號均可管理此專案資料。正式營運前，應加入場站隔離、角色權限、操作稽核及備份。
- 本階段離場費率預設每小時 NT$30、每日上限 NT$300；請依實際營運規則調整 `pricing_rules`。
- 車牌與聯絡資訊屬個人資料，正式營運需依法告知、控管存取及設定保存期限。
