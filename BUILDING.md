# 构建 painter

使用 Python 3.11 或更高版本，在仓库根目录运行以下命令。构建只使用 Python 标准库和仓库中的文件。

~~~powershell
python -B -X utf8 build.py
~~~

`build.py` 中的 `VERSION` 决定安装包文件名和 ZIP 版本说明。生成的 `painter_1.0.0.zip` 位于仓库根目录。构建时会检查十种语言文件并解码核对脚本。

## Building painter

Run the command above from the repository root with Python 3.11 or later. The build uses only the standard library and the files in this repository. It reads `VERSION` from `build.py`, writes `painter_1.0.0.zip` in the repository root, validates all ten language files and checks the decoded script against the source.

The bundled widgets, save helpers and packaging utilities come from [SiRanLib](https://github.com/SiRanOvO/SiRanLib). The [SiRanLib license](third_party/LICENSE-SiRanLib.txt) is included in the ZIP.
