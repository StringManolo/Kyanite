
- Add apk to install everything
- Add only the script in Kyanite Android (in future also PC images but a different one)
- Add bars on top and bottom
- Set real wallpaper timming
- Integrate graphic sever like termux:x11 on kyaniteAndroid (launch a separate window just for graphic frol withit the sh script)
- Xterm apparence + window title
- Country based wallpaper?

#### Termux scripts:

termux-x11 :1 -ac &
socat TCP-LISTEN:6001,bind=127.0.0.1,reuseaddr,fork UNIX-CONNECT:"$TMPDIR/.X11-unix/X1"
