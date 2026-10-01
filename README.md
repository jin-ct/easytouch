<p align="center">
  <img src="icon/icon.ico" alt="易触控图标" width="96" />
</p>

<h1 align="center">易触控优化软件</h1>

<p align="center">
  面向大屏触控一体机的轻量级触控增强工具集
</p>

<p align="center">
  <img src="https://img.shields.io/github/license/jin-ct/easytouch" alt="GitHub License" />
  <img src="https://img.shields.io/github/stars/jin-ct/easytouch" alt="GitHub Repo stars" />
  <img src="https://img.shields.io/github/languages/top/jin-ct/easytouch" alt="GitHub top language" />
  <a href="https://qm.qq.com/q/S66OzuSjM6"><img src="https://img.shields.io/badge/-935986554-white?logo=qq&label=QQ%e4%ba%a4%e6%b5%81%e7%be%a4" alt="QQ交流群" /></a>
</p>

![Banner](docs/img/banner.png)


## 简介

`易触控工具栏` 是一款针对大屏触控一体机的优化软件，包含侧边工具栏以及多种触控优化组件。适用于**学校授课、会议室演讲**等场景，可有效改善大屏触控体验，提高大屏使用效率。  

项目基于 **Qt / Qt Quick** 构建。

## 安装与使用

- **支持系统**：Windows 10（64 位）及以上版本  
- **下载地址**：前往 [Release 页面](https://github.com/jin-ct/easytouch/releases) 获取最新安装包  
- **Tips**：任务栏托盘图标右键（或长按）可打开设置 

## 功能介绍

- ### 微信专项优化

  - **禁用图片查看器自动OCR**：  
    禁用图片查看器自动文字识别功能，防止拖拽图片时误触，请**手动退出微信**后再开启（微信更新后暂时失效，会通过任务计划程序在开机时自动修复）
  - **自动退出微信**：  
    当微信客户端所有窗口关闭时自动结束微信进程（强制结束微信进程，可能会导致微信未完成清理工作）
  - **微信触控助手（已失去作用）**:  
    ~~微信 PC 版升级至 4.0 后尚未正式支持触控操作~~。微信触控助手通过覆盖透明窗口的方式，为微信增加触控支持，同时不影响鼠标操作；在触控屏环境下，仍可使用部分微信新功能（如框选等）。  
    可在软件设置中手动关闭该功能；将微信窗口**置顶时失效**（可用作临时关闭）。

- ### 软件启动提示助手

  - **功能说明**：  
      当系统中有软件启动时（已过滤一些无关进程），显示一个弹窗，以提醒用户要耐心等待启动，防止重复启动软件。点击下方蓝色小字“忽略该进程”可将误判进程移入黑名单。

- ### 屏幕移位（屏幕局部实时镜像）

  - **功能说明**：  
    将屏幕中框选的局部区域进行**实时镜像**，显示到一个可移动、可缩放的独立窗口中，并支持保存镜像配置，便于下次快速开启。  

- ### 更多功能 (部分)

  - **关闭当前窗口**：模拟 `Alt + F4`，在大屏触控场景下更便捷地关闭窗口  
  - **系统音量调节**：在全屏播放 PPT / 视频时快速调节音量  
  - **屏幕批注**：支持在动态背景上进行批注  
  - **随机数生成**：可一次生成多个随机数，结果以卡片形式展示，并自动记住数值范围  
  - **U 盘辅助功能**：一键打开 / 弹出 U 盘；当 U 盘插入时发送“点击打开 U 盘”的系统通知

## 贡献与反馈

如果您有意向对易触控做出贡献，欢迎提交[拉取请求](https://github.com/jin-ct/easytouch/pulls)，
也欢迎通过[议题](https://github.com/jin-ct/easytouch/issues)提交 Bug 报告或功能请求。

由于我的开发时间有限，但有经常有一些不错的想法，如果您想为项目贡献一些新特性的代码但暂时没有想法时，欢迎到[QQ交流群](https://qm.qq.com/q/S66OzuSjM6)中与我交流。

#### 下面是构建项目和开发时的注意事项：
  - 构建项目的Qt版本不低于Qt6, 推荐开发时使用Qt6.8.3
  - 程序主入口为main.cpp, 加载UI时先加载Splash.qml，等配置文件读取完毕后再加载Main.qml

## 项目依赖

  - [Qt](https://qt-project.org)
  - [FluentUI](https://github.com/zhuzichu520/FluentUI)

## Star History

<a href="https://www.star-history.com/?repos=jin-ct%2Feasytouch&type=date&legend=top-left">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=jin-ct/easytouch&type=date&theme=dark&legend=top-left&sealed_token=Ki-aksdKAYS10DyFBjisMvfccqeMlJNUsNHuSc6m1leDQT6MeK-731dyb50_N8NHVjVZP7yjMg0eeNB1DDDevAH9StaSBAzf7IfNYCmtY76pp6fiM86gH8BhEy6hDeHUe2ymt95xgSbR5Xm_pnhQ5YWkBhAcyZFHtCK_IjfjRgSBa_XTYC7E1p0NEbXk" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=jin-ct/easytouch&type=date&legend=top-left&sealed_token=Ki-aksdKAYS10DyFBjisMvfccqeMlJNUsNHuSc6m1leDQT6MeK-731dyb50_N8NHVjVZP7yjMg0eeNB1DDDevAH9StaSBAzf7IfNYCmtY76pp6fiM86gH8BhEy6hDeHUe2ymt95xgSbR5Xm_pnhQ5YWkBhAcyZFHtCK_IjfjRgSBa_XTYC7E1p0NEbXk" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=jin-ct/easytouch&type=date&legend=top-left&sealed_token=Ki-aksdKAYS10DyFBjisMvfccqeMlJNUsNHuSc6m1leDQT6MeK-731dyb50_N8NHVjVZP7yjMg0eeNB1DDDevAH9StaSBAzf7IfNYCmtY76pp6fiM86gH8BhEy6hDeHUe2ymt95xgSbR5Xm_pnhQ5YWkBhAcyZFHtCK_IjfjRgSBa_XTYC7E1p0NEbXk" />
 </picture>
</a>