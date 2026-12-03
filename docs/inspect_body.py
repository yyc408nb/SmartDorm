# -*- coding: utf-8 -*-
from docx import Document
from docx.oxml.ns import qn
p = r"C:\Users\y'y'c\Downloads\移动应用开发基础_期末大作业个人报告模板.docx"
d = Document(p)
body = d.element.body
pi = ti = 0
for i, child in enumerate(body.iterchildren()):
    tag = child.tag.split('}')[-1]
    sect = child.find('.//' + qn('w:sectPr')) is not None
    txt = ''
    if tag == 'p':
        txt = d.paragraphs[pi].text[:30]
        pi += 1
    elif tag == 'tbl':
        txt = 'TABLE ' + str(ti)
        ti += 1
    print(i, tag, 'SECT' if sect else '', repr(txt))
