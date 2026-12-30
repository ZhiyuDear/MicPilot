<p align="center"><img src="Assets/MicPilot.svg" width="144" alt="MicPilot"></p>

# MicPilot 1.2.1

**让蓝牙耳机随时准备好听写，播放音乐时自动释放麦克风。**

**Keep your Bluetooth headset ready for dictation and release its microphone when audio plays.**

MicPilot 是一款 macOS 菜单栏应用。它让默认蓝牙麦克风保持激活，减少按下语音输入按钮后等待耳机连接的时间。它可以配合 Codex 等带听写功能的应用使用。

MicPilot is a macOS menu bar app that keeps the default Bluetooth microphone active to reduce the wait after you press the dictation button. It works alongside apps with voice input, such as Codex.

## 手动安装 · Manual installation

MicPilot 可独立运行，无需安装 Mic KeepWarm 或 Homebrew。编译需要 macOS 和 Xcode 命令行工具。

MicPilot runs independently of Mic KeepWarm and Homebrew. Building it requires macOS and Xcode Command Line Tools.

### 1. 准备编译工具 · Prerequisites

如果尚未安装命令行工具，在终端执行以下命令，按提示完成安装后再继续。已安装可跳过。

If you do not have the command line tools, run this command in Terminal and finish the installation before continuing. Otherwise, skip this step.

```sh
xcode-select --install
```

### 2. 下载、编译并启动 · Download, build and launch

首次安装时，在终端中运行以下命令。如果已下载 ZIP，请先解压并进入包含 `build.sh` 的目录，只运行最后两行。若已有 MicPilot 在运行，先从菜单栏退出。

For a fresh install, run these commands in Terminal. If you downloaded the ZIP, extract it, open the directory containing `build.sh` in Terminal, and run only the last two lines. Quit any running copy of MicPilot from the menu bar first.

```sh
git clone https://github.com/ZhiyuDear/MicPilot.git
cd MicPilot
bash build.sh
open MicPilot.app
```

### 3. 允许麦克风访问 · Allow microphone access

首次启动时允许 MicPilot 使用麦克风。在「系统设置 → 声音 → 输入」中选择蓝牙耳机，然后关闭设置窗口。

Allow microphone access when prompted. In **System Settings → Sound → Input**, select your Bluetooth headset, then close System Settings.

启动后可以关闭终端。公开版构建脚本不会添加登录项。若要登录时自动启动，请将生成的 `MicPilot.app` 移至「应用程序」，再手动添加到 macOS 登录项。

You can close Terminal after launch. The public build script does not add a login item. To start MicPilot at login, move the built `MicPilot.app` to Applications and add it to your macOS login items.

## 菜单栏指南 · Menu bar guide

MicPilot 自动跟随 macOS 首选语言。首选语言为中文时显示简体中文，其余情况显示英文。

MicPilot follows the first preferred macOS language. It displays Simplified Chinese for Chinese and English for all other languages.

| 菜单文字 · Label | 中文说明 | English |
| --- | --- | --- |
| 语音就绪 | 已收到所示耳机的音频帧，可以开始听写。 | MicPilot is receiving audio frames from the named headset. You can start dictating. |
| 播放中 · 已释放麦克风 | 检测到持续播放，耳机可以恢复立体声。 | Sustained playback was detected. The headset can return to stereo. |
| 等待蓝牙麦克风成为默认输入 | 请在系统声音设置中选择蓝牙耳机作为输入。 | Select a Bluetooth headset as the system input. |
| 暂停保活 / 恢复自动保活 | 暂时释放麦克风，或恢复自动切换。 | Release the microphone temporarily or resume automatic switching. |
| 麦克风权限… | 打开系统麦克风权限设置。 | Open microphone privacy settings. |
| 退出 MicPilot | 停止保活并退出应用。 | Release the microphone and quit the app. |

## 自动切换与限制 · Switching behavior and limits

- **播放检测**：持续输出音频约 1 至 1.5 秒后，MicPilot 会释放麦克风。停止播放约 6 秒后，它会尝试重新连接。视频和静音音频流也可能触发切换。  
  **Playback detection** — MicPilot releases the microphone after about 1–1.5 seconds of continuous audio output. It tries to reconnect about 6 seconds after playback stops. Videos and silent audio streams can also trigger switching.
- **设备选择**：应用跟随 macOS 默认输入，按蓝牙或低功耗蓝牙传输类型识别设备，不更改系统设置。内置、USB 和虚拟输入不参与保活。  
  **Device selection** — MicPilot follows the macOS default input and checks for Bluetooth or Bluetooth LE transport. It leaves system settings unchanged and skips built-in, USB, and virtual inputs.
- **音质与续航**：保活可能使耳机处于通话模式，出现耳返、音质降低或耗电增加。如果其他应用也在用麦克风，MicPilot 释放后耳机仍可能保持通话模式。  
  **Sound and battery** — Keeping the microphone active may put the headset in call mode, causing sidetone, reduced audio quality, or higher battery use. Other apps using the microphone can keep the headset in call mode even after MicPilot releases it.

## 隐私 · Privacy

保活时，MicPilot 持续访问麦克风，macOS 可能显示橙色指示灯。音频回调只更新最近收到音频帧的时间。MicPilot 不保存、转写或上传音频。设备名称仅在本机界面显示，设备标识用于匹配输入。播放检测在本机读取音频进程状态和应用标识，不记录播放历史。公开版不写入设备状态文件。

While keeping the microphone active, MicPilot continuously accesses it, so macOS may show an orange indicator. The audio callback updates only the time of the latest frame. MicPilot does not save, transcribe, or upload audio. It displays device names locally and uses device identifiers to match inputs. Playback detection reads audio process activity and app identifiers locally without logging playback history. The public build does not write a device status file.

## 验证 · Verification

构建后运行以下命令，检查设备分类和切换时序。  
After building, run this command to check device classification and switching logic.

```sh
MicPilot.app/Contents/MacOS/MicPilot --test
```

硬件测试需单独进行。切换默认蓝牙输入，确认菜单显示新设备名。播放音乐，确认麦克风已释放。停止播放后，等待「语音就绪」重新出现。AirPods 尚未完成真机验证。

Test hardware separately. Change the default Bluetooth input and check that the menu shows the new device name. Play music and check that the microphone is released. Stop playback and wait for the ready status to return. Testing with physical AirPods is still pending.

## 致谢 · Acknowledgements

麦克风保活思路参考了 Drew Burchfield 的 [macOS Mic KeepWarm](https://github.com/drewburchfield/macos-mic-keepwarm)。原项目的 MIT 许可原文及中文参考译文见 [THIRD-PARTY-LICENSE.txt](THIRD-PARTY-LICENSE.txt)。

The microphone keep-alive approach was inspired by Drew Burchfield’s [macOS Mic KeepWarm](https://github.com/drewburchfield/macos-mic-keepwarm). See [THIRD-PARTY-LICENSE.txt](THIRD-PARTY-LICENSE.txt) for the original project’s MIT license and a Chinese translation for reference.
