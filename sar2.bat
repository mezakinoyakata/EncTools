for %%a in (%*) do "%~dp0mp4box.exe" -add %%a:par=4:3 -new "%%~dpna_out.mp4"
