#!/usr/bin/env bash
# 检查编出来的 mutool:tests/check.sh <mutool 的路径> <平台>
#   断言(FAIL 就让构建失败):体积、没嵌入字体的中文能抽字也能画出来、表格认得出、加密文件不给密码打不开、Windows 不依赖 VC 运行库;
#   记录(NOTE):cowork 接它时要知道的命令行行为 —— 数页、页码范围、写到标准输出、出图格式,答案直接打在日志里。
set -u
M="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
P="$2"
HERE="$(cd "$(dirname "$0")" && pwd)"
W="$(mktemp -d)"
cd "$W"
fail=0
ok() { echo "OK    $*"; }
bad() { echo "FAIL  $*"; fail=1; }
note() { echo "NOTE  $*"; }
PY=python3
command -v python3 >/dev/null 2>&1 || PY=python
"$PY" "$HERE/make_samples.py" . >/dev/null || { echo "FAIL  生成样本失败"; exit 1; }

size=$(wc -c < "$M" | tr -d ' ')
note "体积 $size 字节"
if [ "$size" -lt 26000000 ]; then ok "体积在 26 MB 以内"; else bad "体积 $size 超过 26 MB"; fi

case "$P" in
  linux-*)
    note "依赖(ldd):"; ldd "$M" | sed 's/^/        /'
    extra="$(ldd "$M" | grep -vE 'linux-vdso|libc\.so|libm\.so|ld-linux|libpthread|libdl\.so|librt\.so')"
    if [ -z "$extra" ]; then ok "只依赖系统的 C 库"; else bad "多依赖了:$extra"; fi ;;
  macos-*)
    note "依赖(otool -L):"; otool -L "$M" | sed 's/^/        /'
    if otool -L "$M" | tail -n +2 | grep -vE '^\s*/usr/lib/|^\s*/System/' | grep -q .; then bad "依赖了系统以外的库(用户机器上没有)"; else ok "只依赖系统库"; fi
    note "最低系统版本:"; otool -l "$M" | grep -E '^ *(minos|version) ' | sed 's/^/        /' ;;
  windows-*)
    VSW="/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe"
    DB="$("$VSW" -latest -find 'VC/Tools/MSVC/**/bin/Hostx64/x64/dumpbin.exe' | head -1 | tr -d '\r')"
    deps="$("$DB" -nologo -dependents "$(cygpath -w "$M")" | grep -i '\.dll' | sed 's/^ *//')"
    note "依赖(dumpbin):"; echo "$deps" | sed 's/^/        /'
    if echo "$deps" | grep -qiE 'vcruntime|msvcp'; then bad "依赖 VC 运行库,干净的 Windows 上起不来"; else ok "不依赖 VC 运行库"; fi ;;
esac

# 这台机器跑不跑得了(macos-x64 在 Apple 芯片的机器上要 Rosetta)
if ! "$M" show cjk.pdf trailer/Root/Pages/Count >count.txt 2>err.txt; then
  echo "======================================================================"
  echo "NOTE  这台构建机跑不了 $P 的 mutool($(head -1 err.txt)):只做了上面的静态检查,运行测试没做"
  echo "======================================================================"
  exit $fail
fi

# 1. 数页
note "数页 show trailer/Root/Pages/Count:$(tr -d '\r' < count.txt)"
if [ "$(tr -d '\r\n ' < count.txt)" = 3 ]; then ok "数页"; else bad "数页给的是 $(cat count.txt)"; fi
note "info 的开头:"; "$M" info cjk.pdf 2>&1 | head -6 | sed 's/^/        /'

# 2. 抽字写到标准输出(-o -)、页码范围
if "$M" convert -F text -o - cjk.pdf 1 >t1.txt 2>e1.txt && grep -q '中文没有嵌入字体的测试' t1.txt; then ok "convert -F text -o - 写到标准输出,没嵌入字体的中文抽得出"; else bad "convert -o - 抽字:$(head -c 300 t1.txt) $(head -c 300 e1.txt)"; ls -la; fi
"$M" draw -F txt -o - cjk.pdf 1 >t1d.txt 2>/dev/null && note "draw -F txt -o - 也行:$(grep -c '中文' t1d.txt) 行带中文" || note "draw -F txt -o - 不行"
"$M" convert -F text -o - cjk.pdf 2-3 >t23.txt 2>/dev/null
if grep -q 'Page two' t23.txt && ! grep -q '中文' t23.txt; then ok "页码范围 2-3"; else bad "页码范围 2-3:$(head -c 200 t23.txt)"; fi
"$M" convert -F text -o - cjk.pdf N >tn.txt 2>/dev/null
if [ -z "$(tr -d ' \r\n\f' < tn.txt)" ]; then ok "N 是最后一页;纯图页抽出来是空的"; else bad "最后一页(纯图)抽出了:$(head -c 200 tn.txt)"; fi
"$M" convert -F text -o - cjk.pdf 1,3 >t13.txt 2>/dev/null
note "页码 1,3:$(grep -c . t13.txt) 行非空;换页符个数 $(tr -cd '\f' < t13.txt | wc -c | tr -d ' ')"
note "整份抽字:换页符个数 $("$M" convert -F text -o - cjk.pdf 2>/dev/null | tr -cd '\f' | wc -c | tr -d ' ')"

# 3. 出图:写到标准输出、格式
if "$M" draw -F png -r 72 -o - cjk.pdf 1 >p1.png 2>/dev/null && [ "$(head -c 4 p1.png | od -An -tx1 | tr -d ' \n')" = 89504e47 ]; then ok "draw -F png -o - 写到标准输出"; else bad "draw png 到标准输出:$(head -c 16 p1.png | od -An -tx1)"; fi
for f in jpeg jpg pam pgm; do
  if "$M" draw -F $f -r 30 -o out.$f cjk.pdf 1 2>/dev/null && [ -s out.$f ]; then note "出图格式 $f:能"; else note "出图格式 $f:不能"; fi
done
"$M" draw -F pgm -r 72 -o p1.pgm cjk.pdf 1 2>/dev/null
"$M" draw -F pgm -r 72 -o p3.pgm cjk.pdf 3 2>/dev/null
dark() { "$PY" -c 'import sys
d=open(sys.argv[1],"rb").read(); parts=d.split(b"\n",3); print(sum(1 for b in parts[3] if b<128))' "$1"; }
d1=$(dark p1.pgm); d3=$(dark p3.pgm)
note "第 1 页(中文)深色像素 $d1,第 3 页(纯图)$d3"
if [ "$d1" -gt 300 ]; then ok "没嵌入字体的中文画得出来(用自带的后备字体)"; else bad "没嵌入字体的中文画出来几乎是空白"; fi

# 4. 表格
"$M" convert -F csv -o - table.pdf 1 >tb.csv 2>/dev/null
note "找表格(csv):"; sed 's/^/        /' tb.csv
if grep -q 'Licence' tb.csv && grep 'Licence' tb.csv | grep -q '4560.00'; then ok "表格认得出,同一行的格子在一起"; else bad "表格没认出来"; fi
"$M" convert -F csv -o - cjk.pdf 1 >nt.csv 2>/dev/null
note "没有表格的页 csv 输出 $(wc -c < nt.csv | tr -d ' ') 字节"

# 5. 加密
"$M" clean -E aes-256 -U u1 -O o1 cjk.pdf enc.pdf >/dev/null 2>&1
if "$M" convert -F text -o - enc.pdf 1 >te.txt 2>ee.txt; then code=0; else code=$?; fi
note "加密文件不给密码:退出码 $code,报错 $(head -c 200 ee.txt | tr '\n' ' ')"
if [ "$code" != 0 ] || ! grep -q '中文' te.txt; then ok "加密文件不给密码读不出"; else bad "加密文件不给密码也读出来了"; fi
"$M" show enc.pdf trailer/Root/Pages/Count >ec.txt 2>&1; note "加密文件数页(不给密码):$(head -c 160 ec.txt | tr '\n' ' ')"
if "$M" convert -p u1 -F text -o - enc.pdf 1 2>/dev/null | grep -q '中文'; then ok "给了密码能读"; else bad "给了密码也读不出"; fi

# 6. 速度(粗测)
s=$(date +%s); for i in 1 2 3 4 5; do "$M" convert -F text -o - cjk.pdf >/dev/null 2>&1; done; e=$(date +%s)
note "抽字 5 次共 $((e - s)) 秒"

[ $fail = 0 ] && echo "全部通过" || echo "有失败项"
exit $fail
