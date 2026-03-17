# EnvManager

macOS 原生應用程式，用於視覺化管理環境變數、Shell 別名與 Shell 函式。

## 功能

### 首次設定

- 首次啟動時引導建立 `~/.env_gui_config` 並在 shell 設定檔中加入 `source` 指令
- 支援 `~/.zprofile`、`~/.zshrc` 等常見設定檔
- 設定完成後，後續啟動不再顯示引導畫面

### 全域環境變數 (Global Variable)

- **應用程式設定**：管理 `~/.env_gui_config` 內的環境變數，可新增、編輯、刪除
- **系統設定**：檢視並編輯 `.zprofile`、`.zshrc`、`.profile` 等系統 shell 設定檔中的變數
- 僅顯示有宣告變數的檔案，空檔或不存在檔案會自動隱藏
- 編輯後需點擊「套用變更」才會寫入檔案
- 若 key 含 `key`、`token`、`secret`、`credential` 等關鍵字，會自動遮蔽數值，可點擊眼睛圖示切換顯示
- 偵測檔案被外部修改時會顯示提示，可重新載入

### 別名 (Aliases)

- 從 shell 設定檔讀取 `alias` 宣告
- 應用程式設定區可新增、編輯、刪除別名
- 系統設定區可編輯、刪除既有別名

### 方法 (Functions)

- 從 shell 設定檔讀取 `function` 宣告
- 應用程式設定區可新增、編輯、刪除函式
- 系統設定區可編輯、刪除既有函式

### 變數集合 (Variable Collections)

- 建立多個命名集合，以資料夾形式顯示於側邊欄
- 每個集合可新增多個 section，或匯入 `.env` 檔案快速建立
- 集合內變數支援新增、編輯、刪除
- 可匯出 section 為 `.env` 檔案
- 資料儲存於 `~/Library/Application Support/EnvManager/collections.json`

### 設定

- **外觀**：淺色 / 深色 / 跟隨系統
- **語言**：English / 繁體中文

## License

MIT License

