# build.ps1 — 把輝夜備忘打包成 dist\KaguyaMemo\KaguyaMemo.exe，並壓成 zip
# 用法（在專案根目錄，也就是 main.py 所在的資料夾）：
#   powershell -ExecutionPolicy Bypass -File build.ps1
#   powershell -ExecutionPolicy Bypass -File build.ps1 -Debug   # 帶主控台視窗，方便看錯誤
param([switch]$Debug)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

# 0. 獨立的虛擬環境（只裝需要的套件，exe 才不會肥）
if (-not (Test-Path .venv)) { python -m venv .venv }
$py = ".venv\Scripts\python.exe"
& $py -m pip install --upgrade pip
& $py -m pip install -r requirements.txt pyinstaller pillow
if ($LASTEXITCODE) { throw "套件安裝失敗" }

# 1. shinomiya.png → shinomiya.ico（exe 檔案圖示只吃 .ico）
& $py -c "from PIL import Image; Image.open('shinomiya.png').save('shinomiya.ico', sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)])"
if ($LASTEXITCODE) { throw "轉換圖示失敗" }

# 2. 清掉上一次的輸出
Remove-Item -Recurse -Force build, dist -ErrorAction SilentlyContinue

# 3. 打包（資料夾版 onedir：常駐程式啟動比較快）
$mode = if ($Debug) { "--console" } else { "--windowed" }
& $py -m PyInstaller --noconfirm $mode --name KaguyaMemo `
    --icon shinomiya.ico `
    --add-data "qml;qml" `
    --add-data "fonts;fonts" `
    --add-data "shinomiya.png;." `
    main.py
if ($LASTEXITCODE) { throw "PyInstaller 失敗" }

# 4. 壓成 zip 方便發給別人
Compress-Archive -Path dist\KaguyaMemo -DestinationPath dist\KaguyaMemo.zip -Force

Write-Host ""
Write-Host "完成：dist\KaguyaMemo\KaguyaMemo.exe" -ForegroundColor Green
Write-Host "發佈用：dist\KaguyaMemo.zip" -ForegroundColor Green
