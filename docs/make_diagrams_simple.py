# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw, ImageFont
import math

FONT = r"C:\Windows\Fonts\msyh.ttc"
FONTB = r"C:\Windows\Fonts\msyhbd.ttc"
BG = "#f5f3ed"
INK = "#20231f"
MUTED = "#6f756b"
CARD = "#ffffff"
LINE = "#c9c4b6"
LIME = "#d8f26a"
DARK = "#23281f"

def f(s, b=False):
    return ImageFont.truetype(FONTB if b else FONT, s)

def arrow(d, x1, y1, x2, y2, color="#8f9588", w=4):
    d.line([x1, y1, x2, y2], fill=color, width=w)
    ang = math.atan2(y2 - y1, x2 - x1)
    s = 11
    p1 = (x2 - s * math.cos(ang - 0.55), y2 - s * math.sin(ang - 0.55))
    p2 = (x2 - s * math.cos(ang + 0.55), y2 - s * math.sin(ang + 0.55))
    d.polygon([(x2, y2), p1, p2], fill=color)

# ---------------- architecture ----------------
W, H = 1200, 760
img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)
d.text((52, 34), "栖光 · 系统整体架构", font=f(30, True), fill=INK)
d.text((52, 74), "五层结构 · 表现层不写规则 · 领域层不依赖 UI · Store 是唯一状态入口", font=f(15), fill=MUTED)

layers = [
    ("ArkUI 表现层", "Index（5 Tab）· 规则编辑 · 设备详情 · 环境模拟 · 自定义卡片"),
    ("AppStore 应用服务层", "唯一状态容器 · 业务入口 · 日志写入 · 防抖持久化"),
    ("RuleEngine 领域层", "条件求值 · ALL/ANY · 冷却 · 优先级 · 冲突让行 · 动作边界"),
    ("Preferences 持久化层", "state_json · schemaVersion=1 · 启动恢复 · 损坏回退"),
    ("纯数据模型层", "Device · SensorState · Rule · Scene · LogEntry · AppState"),
]
x, w, y0, bh, gap = 60, 850, 112, 84, 22
for i, (title, sub) in enumerate(layers):
    y = y0 + i * (bh + gap)
    d.rounded_rectangle([x, y, x + w, y + bh], radius=14, fill=CARD, outline=LINE, width=2)
    d.text((x + 22, y + 12), title, font=f(23, True), fill=INK)
    d.text((x + 22, y + 47), sub, font=f(14), fill=MUTED)
    if i < len(layers) - 1:
        arrow(d, x + w // 2, y + bh, x + w // 2, y + bh + gap - 2)

d.rounded_rectangle([950, 118, 1145, 170], radius=14, fill=LIME, outline=LIME, width=2)
d.text((972, 132), "本人负责：全部模块", font=f(16, True), fill="#1c2115")
d.text((950, 188), "个人独立完成\n无组员分工", font=f(14), fill=MUTED, spacing=6)

d.text((950, 300), "关键原则", font=f(16, True), fill=INK)
for j, line in enumerate(["表现层不写业务规则", "领域层可被 Node 测试", "所有执行结果必须落日志"]):
    d.text((950, 332 + j * 30), "· " + line, font=f(13), fill=MUTED)

img.save(r"C:\dev\SmartDorm\docs\images\architecture.png", quality=95)

# ---------------- flow ----------------
W, H = 1200, 860
img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)
d.text((52, 30), "栖光 · 规则评估与执行流程", font=f(30, True), fill=INK)
d.text((52, 70), "从环境变化到设备动作，再到可追溯日志与本地持久化", font=f(15), fill=MUTED)

mx, mw = 310, 570
steps = [
    ("① 输入上下文", "AppState（设备/规则/环境）+ 当前时间 now", CARD),
    ("② 逐条求值", "actualValue → compareValue；ALL / ANY 组合", CARD),
    ("③ 冷却期判断", "now - lastTriggeredAt < cooldownSec × 1000", "#eef6cf"),
    ("④ 候选规则排序", "priority 降序；同优先级按 lastTriggeredAt 升序", CARD),
    ("⑤ 设备占用检查", "同一轮中一台设备只能被一条规则占用", "#eef6cf"),
    ("⑥ 执行并记录", "在线校验 → 写入属性 → clamp → 更新统计与日志", CARD),
    ("⑦ commit 与恢复", "防抖写 Preferences → revision+1 → UI 刷新", DARK),
]
ys = []
y = 104
for i, (title, sub, fillc) in enumerate(steps):
    h = 68
    d.rounded_rectangle([mx, y, mx + mw, y + h], radius=12, fill=fillc,
                        outline=LINE if fillc != DARK else DARK, width=2)
    tc = INK if fillc != DARK else "#f4f1e9"
    sc = MUTED if fillc != DARK else "#b9c0ad"
    d.text((mx + 18, y + 9), title, font=f(20, True), fill=tc)
    d.text((mx + 18, y + 38), sub, font=f(12.5), fill=sc)
    ys.append((y, y + h))
    if i < len(steps) - 1:
        arrow(d, mx + mw // 2, y + h, mx + mw // 2, y + h + 20)
    y += h + 20

# side branches
sx, sw = 930, 230
def side(y, t1, t2, fillc="#fff8ef", outline="#e2c9a6", tc="#7a4b22"):
    d.rounded_rectangle([sx, y, sx + sw, y + 66], radius=11, fill=fillc, outline=outline, width=2)
    d.text((sx + 12, y + 9), t1, font=f(15, True), fill=tc)
    d.text((sx + 12, y + 35), t2, font=f(11), fill="#8b6a4c")

# branch from step 3 and 5
arrow(d, mx + mw, ys[2][0] + 34, sx, ys[2][0] + 34, "#b98a5e", 3)
side(ys[2][0] - 4, "冷却中 → 跳过", "条件满足但不执行")
arrow(d, mx + mw, ys[4][0] + 34, sx, ys[4][0] + 34, "#b98a5e", 3)
side(ys[4][0] - 4, "已被占用 → 让行", "记录冲突原因，继续下一动作")

# left note
d.rounded_rectangle([52, 470, 275, 585], radius=12, fill=CARD, outline=LINE, width=2)
d.text((68, 484), "条件源", font=f(15, True), fill=INK)
d.text((68, 511), "温度 / 湿度 / 光照 / CO₂", font=f(12), fill=MUTED)
d.text((68, 533), "有人 / 时段 / 设备开启", font=f(12), fill=MUTED)
d.text((68, 555), "设备不存在返回 -1", font=f(11), fill="#8b6a4c")

d.rounded_rectangle([52, 610, 275, 725], radius=12, fill=CARD, outline=LINE, width=2)
d.text((68, 624), "动作边界", font=f(15, True), fill=INK)
d.text((68, 651), "灯光 5—100%；风速 10—100%", font=f(12), fill=MUTED)
d.text((68, 673), "空调 16—30°C；加湿 30—80%", font=f(12), fill=MUTED)
d.text((68, 695), "窗帘 0—100%", font=f(12), fill=MUTED)

d.text((52, 800), "离线设备：跳过该动作，其余动作继续；整条规则全部失败时不更新触发次数。", font=f(12), fill=MUTED)

img.save(r"C:\dev\SmartDorm\docs\images\business_flow.png", quality=95)
print("saved")
