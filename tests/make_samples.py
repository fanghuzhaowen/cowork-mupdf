#!/usr/bin/env python3
"""生成测试用的 PDF(只用标准库,内容全是手写的,不含任何真实文档):
  cjk.pdf   第 1 页:没嵌入字体的中文(STSong-Light,要靠 mutool 自带的后备字体显示)
            第 2 页:英文(Helvetica,也不嵌入)
            第 3 页:没有文字,只画一块灰色(模拟扫描件 / 纯图页)
  table.pdf 一张带框线的 4 x 4 表格
"""
import sys


def pdf(pages, fonts):
    """pages: [内容流]; fonts: {名字: 字体对象的字典文本}"""
    objs = {1: "<< /Type /Catalog /Pages 2 0 R >>"}
    n = 3
    font_ids = {}
    for name, body in fonts.items():
        font_ids[name] = n
        objs[n] = body
        n += 1
    res = " ".join(f"/{k} {v} 0 R" for k, v in font_ids.items())
    kids = []
    for stream in pages:
        data = stream.encode("latin-1")
        objs[n] = f"<< /Length {len(data)} >>\nstream\n{stream}\nendstream"
        objs[n + 1] = f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents {n} 0 R /Resources << /Font << {res} >> >> >>"
        kids.append(n + 1)
        n += 2
    objs[2] = f"<< /Type /Pages /Kids [{' '.join(f'{k} 0 R' for k in kids)}] /Count {len(kids)} >>"
    out = "%PDF-1.4\n"
    offs = {}
    for k in sorted(objs):
        offs[k] = len(out.encode("latin-1"))
        out += f"{k} 0 obj\n{objs[k]}\nendobj\n"
    xref = len(out.encode("latin-1"))
    size = max(objs) + 1
    out += f"xref\n0 {size}\n0000000000 65535 f \n"
    for k in range(1, size):
        out += f"{offs[k]:010d} 00000 n \n" if k in offs else "0000000000 65535 f \n"
    out += f"trailer\n<< /Size {size} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n"
    return out.encode("latin-1")


def ucs2(s):
    return "<" + "".join(f"{ord(c):04X}" for c in s) + ">"


HELV = "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
SONG = ("<< /Type /Font /Subtype /Type0 /BaseFont /STSong-Light /Encoding /UniGB-UCS2-H /DescendantFonts "
        "[<< /Type /Font /Subtype /CIDFontType0 /BaseFont /STSong-Light /CIDSystemInfo << /Registry (Adobe) /Ordering (GB1) /Supplement 4 >> "
        "/FontDescriptor << /Type /FontDescriptor /FontName /STSong-Light /Flags 6 /FontBBox [0 -200 1000 900] /ItalicAngle 0 "
        "/Ascent 880 /Descent -120 /CapHeight 700 /StemV 80 >> /DW 1000 >>] >>")

cjk_lines = ["中文没有嵌入字体的测试", "第二行：宋体、黑体与楷体"]
p1 = "BT /S 24 Tf 34 TL 60 760 Td " + " ".join(f"{ucs2(l)} Tj T*" for l in cjk_lines) + " ET"
p2 = "BT /H 20 Tf 60 760 Td (Page two: plain Helvetica text) Tj ET"
p3 = "0.6 g 60 300 470 400 re f"

rows = [["Item", "Qty", "Price", "Amount"], ["Licence", "12", "380.00", "4560.00"],
        ["Hosting", "1", "2400.00", "2400.00"], ["Training", "3", "800.00", "2400.00"]]
x0, y0, cw, rh = 60, 760, 110, 28
grid = []
for i in range(len(rows) + 1):
    grid.append(f"{x0} {y0 - i * rh} m {x0 + cw * 4} {y0 - i * rh} l S")
for j in range(5):
    grid.append(f"{x0 + j * cw} {y0} m {x0 + j * cw} {y0 - rh * len(rows)} l S")
cells = []
for i, row in enumerate(rows):
    for j, cell in enumerate(row):
        cells.append(f"BT /H 12 Tf {x0 + j * cw + 8} {y0 - i * rh - 19} Td ({cell}) Tj ET")
table = "0.8 w " + " ".join(grid) + " " + " ".join(cells)

out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
with open(f"{out_dir}/cjk.pdf", "wb") as f:
    f.write(pdf([p1, p2, p3], {"S": SONG, "H": HELV}))
with open(f"{out_dir}/table.pdf", "wb") as f:
    f.write(pdf([table], {"H": HELV}))
print("samples ok")
