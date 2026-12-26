# 用户和账户

`login`、`su`、`sudo`、`visudo`、`passwd` 和账户管理工具来自 [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth)，完整说明见它的 README。

## 首次启动

交互式启动时如果还没有普通用户，向导会询问用户名和密码，创建属于 `sudo` 组的账户，并保持 `root` 锁定。在 PRoot 下还会为该用户启用自动登录。

## 管理用户

```sh
sudo useradd -m alice
sudo passwd alice
sudo usermod -aG sudo alice
sudo userdel alice
```

用 `sudo visudo` 编辑 `sudo` 规则。新的主目录内容来自 `/etc/skel`。

## 启动选项

| 文件 | 作用 |
| --- | --- |
| `/etc/kyanite/autologin` | 写入用户名后，会话直接以该用户开始，无需密码 |
| `/etc/kyanite/no-firstrun` | 关闭首次启动向导 |
| `/etc/kyanite/no-setuid-fix` | 阻止 init 在每次启动时恢复 KyaniteAuth 程序的 setuid 位 |

从内存运行且没有普通用户的系统会自动以 `root` 进入。

## 安全

在 PRoot 下，用户和文件权限**不**构成安全边界：内核层面并不强制执行。
