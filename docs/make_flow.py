# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw, ImageFont

W, H = 1600, 1060
BG = "#f5f3ed"
INK = "#20231f"
MUTED = "#6f756b"
CARD = "#ffffff"
LINE = "#c9c4b6"
LIME = "#d8f26a"
DARK = "#23281f"
AMBER = "#e9b06a"
RED = "#d9776d"

FONT = r"C:\Windows\Fonts\msyh.ttc"
FONTB = r"C:\Windows\Fonts\msyhbd.ttc"

def f(size, bold=False):
    return ImageFont.truetype(FONTB if bold else FONT, size)

img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)
d.text((54, 34), "栖光 · 规则评估与执行流程", font=f(30, True), fill=INK)
d.text((54, 76), "从环境变化到设备动作，再到可追溯日志与本地持久化", font=f(14), fill=MUTED)

main_x, main_w = 520, 560
side_x, side_w = 1180, 350

def box(y, title, sub="", h=74, fill=CARD, outline=LINE, tcolor=INK, scolor=MUTED):
    d.rounded_rectangle([main_x, y, main_x + main_w, y + h], radius=14, fill=fill, outline=outline, width=2)
    d.text((main_x + 24, y + 15), title, font=f(18, True), fill=tcolor)
    if sub:
        d.text((main_x + 24, y + 43), sub, font=f(12), fill=scolor)

def side(y, title, sub="", h=64, fill="#fff8ef", outline="#e2c9a6", tcolor="#7a4b22"):
    d.rounded_rectangle([side_x, y, side_x + side_w, y + h], radius=12, fill=fill, outline=outline, width=2)
    d.text((side_x + 16, y + 11), title, font=f(14, True), fill=tcolor)
    if sub:
        d.text((side_x + 16, y + 34), sub, font=f(11), fill="#8b6a4c")

def arrow(x1, y1, x2, y2, color="#8f9588", width=2):
    d.line([x1, y1, x2, y2], fill=color, width=width)
    # arrow head
    import math
    ang = math.atan2(y2 - y1, x2 - x1)
    size = 8
    p1 = (x2 - size * math.cos(ang - 0.5), y2 - size * math.sin(ang - 0.5))
    p2 = (x2 - size * math.cos(ang + 0.5), y2 - size * math.sin(ang + 0.5))
    d.polygon([ (x2, y2), p1, p2 ], fill=color)

def down(y1, y2):
    arrow(main_x + main_w // 2, y1, main_x + main_w // 2, y2)

# steps
box(120, "① 输入上下文", "AppState（设备/规则/环境） + 当前时间 now")
down(194, 226)
box(226, "② 遍历已启用规则，逐条求值", "actualValue → compareValue；记录每个条件的实际值与命中状态")
down(300, 332)

# decision 1
box(332, "③ 条件组合是否满足？", "ALL：全部命中　ANY：至少一个命中", h=64, fill="#eef6cf", outline="#c9db8c")
d.text((main_x + 24, 413), "否", font=f(12, True), fill=RED)
arrow(main_x + main_w, 364, side_x, 364)
side(334, "跳过本条规则", "不进入候选集，不产生设备动作")
down(396, 428)

box(428, "④ 是否处于冷却期？", "now - lastTriggeredAt < cooldownSec × 1000", h=64, fill="#eef6cf", outline="#c9db8c")
arrow(main_x + main_w, 460, side_x, 460)
side(430, "跳过并标记冷却", "条件满足但不执行，避免设备频繁动作")
down(492, 524)

box(524, "⑤ 候选规则排序", "priority 降序；同优先级按 lastTriggeredAt 升序")
down(598, 630)

box(630, "⑥ 动作设备是否已被占用？", "同一轮自动化中，一台设备只能被一条规则占用", h=64, fill="#eef6cf", outline="#c9db8c")
arrow(main_x + main_w, 662, side_x, 662)
side(632, "冲突让行", "低优先级动作跳过，并记录“与更高优先级规则冲突”")
down(694, 726)

box(726, "⑦ 执行动作", "在线校验 → 按设备类型写入属性 → clamp 到业务边界")
down(800, 832)

box(832, "⑧ 更新状态并写日志", "lastTriggeredAt / runCount / automationToday / energyToday + LogEntry")
down(906, 938)

box(930, "⑨ commit → 防抖持久化 → UI 刷新", "revision+1 → AppStorage → Preferences.put/flush", h=54, fill=DARK, outline=DARK, tcolor="#f4f1e9", scolor="#b9c0ad")

# left branch notes
d.rounded_rectangle([60, 332, 430, 396], radius=12, fill="#fbfaf6", outline="#d9d5ca", width=1)
d.text((78, 346), "条件求值细节", font=f(13, True), fill=INK)
d.text((78, 368), "温度/湿度/光照/CO₂ 取传感器值；有人取 1/0；", font=f(10), fill=MUTED)
d.text((78, 385), "时段取小时；设备开启取目标设备 power。", font=f(10), fill=MUTED)

d.rounded_rectangle([60, 630, 430, 694], radius=12, fill="#fbfaf6", outline="#d9d5ca", width=1)
d.text((78, 644), "动作边界", font=f(13, True), fill=INK)
d.text((78, 666), "灯光 5—100%；风速 10—100%；空调 16—30°C；", font=f(10), fill=MUTED)
d.text((78, 683), "加湿 30—80%；窗帘 0—100%。", font=f(10), fill=MUTED)

d.text((54, 1015), "说明：离线设备在步骤⑦被拒绝，其余动作继续；若整条规则所有动作都失败，不更新触发次数。", font=f(11), fill=MUTED)

img.save(r"C:\dev\SmartDorm\docs\images\business_flow.png", quality=95)
print("saved")

