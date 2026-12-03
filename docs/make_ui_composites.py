# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw, ImageFont
import os

BASE = r"C:\dev\SmartDorm\docs\images"
FONT = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"

def font(size, bold=False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT, size)

def make(files, labels, out, title):
    W, H = 1400, 1020
    canvas = Image.new("RGB", (W, H), "#f5f3ed")
    d = ImageDraw.Draw(canvas)
    d.text((48, 34), title, font=font(28, True), fill="#20231f")
    d.text((48, 74), "《移动应用开发基础》期末大作业 · 栖光 · 尹岩丛 20240313148", font=font(13), fill="#747a70")
    x0, y0, gap = 48, 118, 34
    pw, ph = 390, 844
    for i, (f, label) in enumerate(zip(files, labels)):
        im = Image.open(os.path.join(BASE, f)).convert("RGB").resize((pw, ph), Image.LANCZOS)
        x = x0 + i * (pw + gap)
        # shadow
        shadow = Image.new("RGBA", (pw + 18, ph + 18), (0, 0, 0, 0))
        sd = ImageDraw.Draw(shadow)
        sd.rounded_rectangle([9, 9, pw + 9, ph + 9], radius=24, fill=(0, 0, 0, 55))
        canvas.paste(shadow, (x - 9, y0 - 9), shadow)
        canvas.paste(im, (x, y0))
        # phone frame
        d.rounded_rectangle([x - 1, y0 - 1, x + pw, y0 + ph], radius=18, outline="#2b2f38", width=2)
        d.text((x + 8, y0 + ph + 16), label, font=font(16, True), fill="#333930")
        d.text((x + 8, y0 + ph + 40), f"0{i + 1}", font=font(11), fill="#9aa092")
    canvas.save(os.path.join(BASE, out), quality=95)
    print("saved", out)

make(["ui_dashboard.png", "ui_devices.png", "ui_rules.png"],
     ["首页 · 环境态势与场景", "设备 · 分区与在线状态", "规则 · 自动化编排"],
     "ui_overview.png", "栖光 · 主要页面（一）")

make(["ui_editor.png", "ui_simulator.png", "ui_logs.png"],
     ["规则编辑 · 条件与动作", "环境模拟 · 实时预判", "日志 · 可追溯执行记录"],
     "ui_detail.png", "栖光 · 主要页面（二）")
