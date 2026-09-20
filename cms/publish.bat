@echo off
rem خروجی آماده برای کپی روی سرور در پوشه publish ساخته می‌شود
dotnet publish src\Cms.csproj -c Release -r win-x64 --self-contained -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o publish
del publish\web.config publish\HospitalCms.pdb 2>nul
echo.
echo Done. Copy the "publish" folder to the server.
