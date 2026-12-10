---
name: file-upload
title: 文件上传漏洞
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd]
severity_hint: 中危~严重
tags: [上传, Webshell, 解析, 路径穿越]
---

# 文件上传

## 适用场景

头像、附件、导入 Excel/CSV、证件照片、富文本图片、压缩包解压、日志上传。

## 授权范围内验证思路

1. 先判断校验维度：扩展名、Content-Type、magic bytes、文件头、二次渲染、对象存储独立域名。
2. 用无害证明文件（如 `test.php.txt`、SVG、HTML）验证是否可执行/可解析；**不要上传真实 webshell**。
3. 关注：
   - 双扩展名 `shell.php.jpg`、大小写 `.Php`、尾随点/空格。
   - `.htaccess`/`web.config` 上传。
   - SVG 内嵌脚本 → XSS。
   - DOCX/XLSX 内嵌 XXE。
   - ZIP 解压路径穿越（Zip Slip）。
4. 若确认可执行，用 `<?php echo "nezha"; ?>` 最小标记证明后立即删除。

## 高危信号

- 上传目录可直接访问且可解析脚本。
- 文件名可穿越写入敏感目录。
- 压缩包解压未校验路径。
- 头像 SVG 触发存储型 XSS。

## 报告要点

- 说明上传点、绕过方式、落地 URL、解析证据。
- 影响：代码执行、XSS、覆盖文件。
- 修复建议：白名单 + magic bytes + 重命名 + 存储与执行分离 + 解压路径校验。
- 验证后清理上传文件。

## 平台提示

- 仅“上传成功但无法访问/解析”通常不收。
- 不要上传破坏性内容；禁止上传含真实恶意代码的文件。
