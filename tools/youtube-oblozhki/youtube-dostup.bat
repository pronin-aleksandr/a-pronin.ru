@echo off
chcp 65001 >nul
title YouTube oblozhki
echo Подключаю доступ Google для обложек YouTube.
echo Не закрывайте это окно, пока в браузере не появится «Готово».
echo.
start "" /b cmd /c "timeout /t 6 /nobreak >nul & start http://localhost:8765/"
ssh -t -L 8765:127.0.0.1:8765 -o ExitOnForwardFailure=yes root@SERVER "python3 /opt/ytcovers/auth.py"
echo.
pause
