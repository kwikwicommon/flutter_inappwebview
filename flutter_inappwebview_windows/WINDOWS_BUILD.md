# Windows WebView MSVC / C++20 修复

本目录位于上游 Git checkout `kwikwicommon/flutter_inappwebview`，远端 `origin` 为 `https://github.com/pichillilorenzo/flutter_inappwebview.git`。工作分支为 `codex/msvc-cxx20`，基准提交为 `990a08098bdc57aef50f9fcf3250628739b98a0a`；修改可直接用 Git diff 审查。

该目录来自上游 `flutter_inappwebview_windows 0.7.0-beta.3` 的 [PR #2936](https://github.com/pichillilorenzo/flutter_inappwebview/pull/2936)，完整提交为 `990a08098bdc57aef50f9fcf3250628739b98a0a`。保留原始 `LICENSE` 和 Dart API。

PR 修复了 MSVC 18 拒绝的类内限定名、缺失的模板常量和错误的返回语句。本工作分支进一步修复本机 C++20 构建实际暴露的两项问题：`std::accumulate` 回调接收移动值，以及默认 map getter 必须在全部 optional getter 重载之后定义。容器 getter 在字段缺失或为 null 时返回空 optional，保持默认值语义。

插件自身声明 C++20，使 C++/WinRT 使用标准 coroutine；移除 experimental coroutine 沉默宏。应用根 CMake 不再覆盖插件语言标准。

`windows/tests/cxx20_utilities_test.cpp` 覆盖字符串连接、variant 转换，以及列表／字典的显式模板调用和缺失／null 默认值。可在 VS x64 开发环境中以 `/std:c++20 /permissive-` 编译，头文件包含目录为本插件 `windows/` 与应用 `windows/flutter/ephemeral/cpp_client_wrapper/include/`。

运行期还修正了异步创建与销毁的所有权：销毁立即取消创建结果的发布；迟到的原生视图立即释放；完成通知覆盖创建失败与取消路径，重复销毁复用同一 Future。Widget 的焦点重试定时器在销毁时取消，几何上报在等待就绪后重新读取已附着的 RenderBox，避免操作旧布局对象。

`test/custom_platform_view_lifecycle_test.dart` 覆盖创建中销毁、创建前销毁、正常销毁、创建失败以及 Widget 卸载期间的迟到回调。在消费应用中使用对应 package 配置执行此测试，不修改 Pub 缓存。

此工作分支用于等待上游完整修复：含上述源码修复且原生使用 C++20 的上游正式版本发布后，切回正式依赖，同步根清单和本机覆盖模板，并完成 Windows 构建、工具测试和网页预览验证。Git checkout 保留，便于追踪上游与审查历史。

关闭多窗口预览时，捕获会话、捕获帧池和逐帧对象均显式调用 `IClosable::Close()`；最后一帧纹理随清理释放。Flutter 外部纹理异步注销期间保留纹理和 bridge，完成后释放，防止渲染回调访问已销毁对象。窗口关闭前解除 WebView 的尺寸及光标回调。

捕获资源关闭在释放帧回调锁之后执行，防止 `Close()` 等待同一把锁导致关闭卡住。最终销毁时在平台线程解除捕获对象事件并释放捕获对象；异步纹理注销回调只负责剩余纹理资源的生命周期。

非 HTTP／HTTPS URL 使用 WebView2 的普通 `Navigate`。`NavigateWithWebResourceRequest` 只用于 HTTP／HTTPS，避免将预览临时 HTML 文件作为自定义 HTTP 请求而导致导航未启动。已有导航策略和脚本隔离继续生效。
