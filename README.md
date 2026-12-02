# cowork-mupdf

给 [cowork](https://github.com/fanghuzhaowen) 客户端用的 **mutool**(MuPDF 的命令行工具)构建。cowork 在设备上看 PDF(抽文字、认表格、出页面图)时,第一次用到才从 cowork 服务器下载这里发布的程序,作为**独立进程**调用。

- **源码**:[MuPDF](https://mupdf.com/) 官方发布的源码包,按固定的 sha256 下载、核对,**不改任何源码文件**。每个 Release 都原样附上对应的源码包(`mupdf-<版本>-source.tar.gz`)。
- **裁剪**:只靠编译参数 —— 只留标准 14 字体与中日韩后备字体(DroidSansFallbackFull),Linux / macOS 再关掉 HTML、XPS、SVG、JavaScript、DOCX 输出等用不上的功能。具体见 [`.github/workflows/build.yml`](.github/workflows/build.yml)。
- **平台**:Windows x64、macOS(Apple 芯片、Intel)、Linux x64。
- **检查**:每个平台编完都用 `tests/` 里手写生成的样本 PDF 跑一遍(没嵌入字体的中文、表格、纯图页、加密文件),见 [`tests/check.sh`](tests/check.sh)。
- **许可**:MuPDF 以 [AGPL-3.0](LICENSE) 发布;这个仓库里的构建脚本与测试同样以 AGPL-3.0 发布。

## 发布

推 `v<MuPDF 版本>-<构建序号>` 形式的标签(如 `v1.28.6-1`)就会编译、检查并发布 Release,附件:

| 文件 | 内容 |
|---|---|
| `mutool-<版本>-<平台>.zip` | `mutool` / `mutool.exe`、`COPYING`、`SOURCE.txt`(对应源码在哪、怎么编的) |
| `mupdf-<版本>-source.tar.gz` | 对应的官方源码包,原样 |
| `SHA256SUMS.txt` | 以上文件的 sha256 |
