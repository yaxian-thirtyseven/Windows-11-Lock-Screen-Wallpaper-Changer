# Windows 11 锁屏壁纸自动换图

每次登录或解锁进入桌面后，脚本从指定文件夹随机选一张与当前不同的图片。下次锁屏时，Windows 会显示选中的图片。锁屏使用 Windows 自带的「图片」模式。

脚本只读取本地图片，不联网。支持 PNG、JPG、JPEG、BMP。把至少两张图片直接放在同一文件夹中即可轮换。

## 安装和使用

1. 打开「设置 → 个性化 → 锁屏界面」，将锁屏背景设为「图片」。
2. 下载 `Update-LockScreenPhoto.ps1`，保存到一个长期保留的目录。右键打开文件属性，如果有「解除锁定」，勾选后点击「确定」。
3. 在脚本目录打开 **Windows PowerShell 5.1**，运行以下命令。将示例路径替换为你的图片文件夹。安装只为当前账户注册计划任务，无需管理员权限。

   ```powershell
   .\Update-LockScreenPhoto.ps1 -Install -ImageFolder 'D:\Wallpapers\LockScreen'
   ```

想马上试一次，可以在同一个窗口运行：

```powershell
Start-ScheduledTask -TaskName 'Windows 11 Lock Screen Wallpaper Changer'
```

等几秒后按 `Win + L` 查看效果。

## 更换图片文件夹

用新路径重新运行安装命令。任务会更新为新路径，放进新文件夹的图片会在下次运行时自动纳入选择。

```powershell
.\Update-LockScreenPhoto.ps1 -Install -ImageFolder 'D:\Wallpapers\NewCollection'
```

如果移动了脚本，也在新位置重新运行安装命令，让计划任务指向新的脚本位置。

## 停用

在脚本目录运行以下命令删除计划任务。当前锁屏图片会保留。

```powershell
.\Update-LockScreenPhoto.ps1 -Uninstall
```
