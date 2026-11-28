# 停車場專家系統

深色科技風格的停車場管理系統前端展示版。

## 展示登入
- 帳號：`admin`
- 密碼：`123456`

## 功能
- 首頁與管理員登入介面
- 營運儀表板：總車位、在場車輛、今日進場、今日營收
- 車位管理：空位、使用中、維護中
- 進出場紀錄與車牌／車位搜尋
- 營運報表與車流圖表

## GitHub Pages
Repository → Settings → Pages → Build and deployment 選擇 **Deploy from a branch**，Branch 選 **main**、資料夾選 **/(root)**，按 Save。

發布網址： https://infosync2018.github.io/parking-expert-system/

## 正式上線注意
目前為純前端展示版，所有數據皆為 JavaScript 模擬資料。登入帳密僅供展示，不具備真正安全性；尚未連接資料庫、車牌辨識、閘門控制、金流或即時設備。正式營運前須建置後端 API、使用者驗證、權限控管及資料庫。
