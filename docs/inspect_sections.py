# -*- coding: utf-8 -*-
from docx import Document
from lxml import etree
import sys
p = r"C:\Users\y'y'c\Downloads\移动应用开发基础_期末大作业个人报告模板.docx"
d = Document(p)
body = d.element.body
ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
sects = body.findall('.//w:sectPr', ns)
print('sectPr count', len(sects))
for i, el in enumerate(sects):
    print('---', i)
    print(etree.tostring(el, encoding='unicode')[:600])
# find page breaks
brs = body.findall('.//w:br', ns)
print('breaks', len(brs), [b.get('{%s}type' % ns['w']) for b in brs])
