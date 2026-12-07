# Build Desktop Pet · 桌宠制作技能

[简体中文](#简体中文) · [English](#english)

![Mote in classic, scarf, and coat outfits](preview.png)

## 简体中文

`$build-desktop-pet` 是一套 Codex 技能。可从已有角色或原创参考图开始制作 Mac 桌宠，也可接手现有桌宠项目。它涵盖角色调研、动画与穿搭、试衣间、待机轮播、定时行为和后续迭代。附带的 Mote 是全新创作的雨滴角色。

### 安装并使用

下载 release ZIP，或者从 GitHub 使用 **Code → Download ZIP** 或克隆仓库。解压后，在仓库根目录执行：

```sh
mkdir -p "$HOME/.agents/skills"
test ! -e "$HOME/.agents/skills/build-desktop-pet" && cp -R skills/build-desktop-pet "$HOME/.agents/skills/"
```

如果已经安装了同名技能，这条命令会保留现有目录。升级时，先备份并移开旧的完整技能目录，再复制新版。只想给当前工程使用时，可以把完整的技能目录放到该工程的 `.agents/skills/`。拿到 GitHub 仓库地址后，也可以在 Codex 里说：`用 $skill-installer 从这个 GitHub 仓库的 skills/build-desktop-pet 安装`，并附上仓库链接。未显示技能时重新打开 Codex。 [Codex 技能文档](https://learn.chatgpt.com/docs/build-skills)

调用示例：

```text
用 $build-desktop-pet，根据我附的原创角色参考图做一只 Mac 桌宠。
它单击挥手、双击跳跃，能右键换衣。请给我可运行的 App 和可继续编辑的项目。
```

### 启动 Mote

需要 **macOS 13+** 和已安装的 Apple Command Line Tools 或 Xcode。首次安装工具可用 `xcode-select --install`。工具就绪后，构建和运行不需要联网、账号或额外的软件包。下面从刚解压的可写仓库目录运行：

```sh
cd skills/build-desktop-pet/assets/mac-starter
./build.sh
open build/Mote.app
./test.sh
./test.sh --window
```

单击挥手，双击跳跃，拖动时跑。双指轻点或右键可手动预览动作、进试衣间或退出。默认 12:00–12:30 喝茶，23:00–06:00 睡觉，使用本地时间；右键可随时试玩。应用是本机编译和签名的，ZIP 提供的是源码。

### 添加穿搭与动作

先把 `mac-starter` 复制到你自己的项目。在 `Resources/pet.json` 的 `outfits` 数组追加：

```json
{"id":"suncoat","label":"晴日外套","color":"BB833E","garment":"coat"}
```

在 `actions` 数组追加以下项目，再把 `"cheer"` 加到 `idleRotation` 末尾。动作也会自动出现在右键菜单。

```json
{"id":"cheer","label":"庆祝","motion":"stretch","duration":1.6}
```

保存后运行 `./test.sh && ./build.sh`，退出旧的 Mote，再打开 `build/Mote.app`。右键选择「晴日外套」，确认出帘后换好，再播放「庆祝」。想让庆祝使用你自己的画面时，把两张 **160×168 透明 PNG** 放进 `Resources/frames/suncoat/`，命名为 `cheer-01.png`、`cheer-02.png`，给上面的动作加上 `"frames":{"suncoat":["frames/suncoat/cheer-01.png","frames/suncoat/cheer-02.png"]}`。定时则在 `schedule` 里加起止时间和动作 ID。完整字段和素材要求见[起步工程参考](skills/build-desktop-pet/references/starter.md)。

独立宠物使用自己的 bundle ID。升级同一只宠物时保留 bundle ID、穿搭和动作 ID，并把上一版放在独立的版本目录。完整制作流程在 [SKILL.md](skills/build-desktop-pet/SKILL.md)。许可见 [MIT](LICENSE)。

## English

`$build-desktop-pet` is a Codex skill for building or extending a standalone Mac desktop pet. It covers reference research, character art, outfits, fitting-room transitions, idle cycles, scheduled scenes, gestures, and later upgrades. The starter includes Mote, an original illustrated raindrop.

### Install and use

Download the release ZIP, use **Code → Download ZIP** on GitHub, or clone the repository. From the repository root:

```sh
mkdir -p "$HOME/.agents/skills"
test ! -e "$HOME/.agents/skills/build-desktop-pet" && cp -R skills/build-desktop-pet "$HOME/.agents/skills/"
```

This leaves an existing installation intact. For an upgrade, move the old skill folder to a backup first and copy the entire new folder. For one project, put the complete skill folder under that project's `.agents/skills/`. If you have the repository link, you can also ask Codex to use `$skill-installer` on `skills/build-desktop-pet` in that repository. Reopen Codex if the skill does not appear. [Codex skill documentation](https://learn.chatgpt.com/docs/build-skills)

```text
Use $build-desktop-pet with my original character references.
Build a Mac desktop pet that waves on click, jumps on double-click,
and changes clothes from the context menu. Include the editable source.
```

### Run Mote

You need **macOS 13+** and Apple's Command Line Tools or Xcode. Use `xcode-select --install` if needed. Once the tools are installed, the starter builds and runs offline. From a writable checkout:

```sh
cd skills/build-desktop-pet/assets/mac-starter
./build.sh
open build/Mote.app
./test.sh
./test.sh --window
```

Click to wave, double-click to jump, or drag to run. Secondary-click for outfits, actions, and Quit. Tea is scheduled for 12:00–12:30 and sleep for 23:00–06:00 in local time. Both are also available in the action menu. The ZIP contains source and builds a locally signed app.

### Add an outfit and an action

Copy `mac-starter` into your project. Append the following outfit and action objects to `outfits` and `actions` respectively in `Resources/pet.json`, then append `"cheer"` to `idleRotation`.

```json
{"id":"suncoat","label":"Sunny Coat","color":"BB833E","garment":"coat"}
```

```json
{"id":"cheer","label":"Cheer","motion":"stretch","duration":1.6}
```

Run `./test.sh && ./build.sh`, quit the old instance, and open the new bundle. Select **Sunny Coat** from **Outfits**, then **Cheer** from **Actions**. To use custom frames, save two **160×168 transparent PNGs** under `Resources/frames/suncoat/` as `cheer-01.png` and `cheer-02.png`, and add `"frames":{"suncoat":["frames/suncoat/cheer-01.png","frames/suncoat/cheer-02.png"]}` to the action. Add start and end times with the action ID to `schedule` to run an action by the clock. See [the starter contract](skills/build-desktop-pet/references/starter.md).

Give a separate pet its own bundle ID. Keep the bundle ID, outfit IDs, and action IDs stable when upgrading a pet, and retain the previous release in its own version directory. See [SKILL.md](skills/build-desktop-pet/SKILL.md) for the full workflow. Released under the [MIT License](LICENSE).
