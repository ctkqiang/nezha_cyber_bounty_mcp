---
name: deepfake-detection-and-analysis
title: Deepfake 检测与分析
description: 分析与检测合成媒体，包括 Deepfake 视频、AI 生成图像和克隆语音音频。当调查潜在的虚假信息行动、验证数字证据的真实性，或评估利用合成媒体实施的社会工程攻击（例如利用语音克隆进行语音钓鱼、利用 Deepfake 视频通话进行鱼叉式钓鱼）时，使用本技能。内容涵盖伪影分析、频域检测、元数据溯源以及自动化检测工具。
platforms: [all]
severity_hint: 按实际影响评估（原难度：advanced）
tags: [deepfake, synthetic-media, ai-voice-clone, disinformation, forensics, incident-response, vishing]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/ai-red-teaming/genai-threats/deepfake-detection-and-analysis/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Deepfake 检测与分析

## 使用场景
- 在验证敏感媒体（高管、政治人物）的真实性时
- 在针对利用语音克隆实施 CEO 冒充 / BEC 诈骗的事件响应过程中
- 在调查虚假信息或影响力行动时
- 在为企业团队培训 Deepfake 识别能力时
- 在构建面向媒体上传门户的防御流水线时


## 前置条件
- 可访问用于测试的目标 AI/ML 系统或本地模型部署
- Python 3.9+ 及相关机器学习库（transformers、torch、openai）
- 理解 LLM 架构与提示词处理流水线
- 已获得 AI 红队测试的授权范围与交战规则

## 工作流程

### 阶段 1：视觉伪影检查（人工）

```bash
# Extract frames from video for detailed analysis
ffmpeg -i suspicious_video.mp4 -vf fps=1/1 out%04d.png

# 留意以下常见视觉伪影：
# 1. 眨眼异常（过于频繁、过少、眼睑不自然）
# 2. 光照/阴影不一致（面部光照与背景不匹配）
# 3. 面部轮廓周围的模糊或边缘伪影（“面具”线）
# 4. 牙齿渲染不自然（AI 难以处理单颗牙齿）
# 5. 肤色不匹配或过度平滑
# 6. 快速移动或手部遮挡（手从面部前方经过）时出现画面故障
# 7. 双眼反射不对称
```

### 阶段 2：元数据与来源分析

```bash
# Check EXIF and metadata for manipulation traces
exiftool suspicious_media.jpg
exiftool suspicious_video.mp4

# 查找：
# - 缺失标准相机元数据（Make、Model）
# - 软件签名（例如 Photoshop、AfterEffects、Stable Diffusion）
# - 时间戳不一致（创建时间与修改时间）
# - GPS 数据缺失或被篡改

# 检查是否存在 C2PA（Coalition for Content Provenance and Authenticity）清单
# 许多合法 AI 工具现在会嵌入水印或来源数据

# 搜索源媒体（反向图片搜索）
# 将分离出的面部或背景提交至 Yandex/Google 图片搜索
# 以找到原始未篡改的素材
```

### 阶段 3：自动化图像/视频检测

```python
# 使用 Python 与 OpenCV/Dlib/PyTorch 进行自动化检测

import cv2
import dlib
import numpy as np
# from deepfake_models import load_detector (example API)

def extract_face_landmarks(image_path):
    """分析面部特征点，寻找不自然的定位或随时间的抖动。"""
    detector = dlib.get_frontal_face_detector()
    predictor = dlib.shape_predictor('shape_predictor_68_face_landmarks.dat')

    img = cv2.imread(image_path)
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    faces = detector(gray)

    for face in faces:
        landmarks = predictor(gray, face)
        # 分析对称性与比例
        # Deepfake 往往会破坏自然的生物特征比例

# 频域分析
# Deepfake 往往缺乏真实图像中存在的高频细节
def frequency_analysis(image_path):
    img = cv2.imread(image_path, 0)
    f = np.fft.fft2(img)
    fshift = np.fft.fftshift(f)
    magnitude_spectrum = 20*np.log(np.abs(fshift))
    # 分析幅度谱，寻找明显的 GAN/扩散模型伪影
```

### 阶段 4：语音克隆（音频）分析

```python
# 音频分析对现代语音钓鱼攻击至关重要

import librosa
import numpy as np

def analyze_audio_artifacts(audio_path):
    # 加载音频
    y, sr = librosa.load(audio_path)

    # 1. 检查不自然的呼吸模式
    # AI 语音往往缺少呼吸声，或呼吸位置不自然

    # 2. 频谱图分析
    # 寻找频率截断（合成语音通常会丢弃 10kHz 以上的频率）
    S = librosa.feature.melspectrogram(y=y, sr=sr)

    # 3. 分析语速与情感
    # 情感是否与语义内容匹配？

    # 4. 检查机器人式的金属回声（声码器伪影）
    # 常见于较旧或快速生成的语音克隆

# 使用商业/开源检测 API
# 例如 Resemble AI Detect、AI Voice Detector
```

### 阶段 5：评估投递机制

```bash
# Deepfake 很少凭空出现。分析攻击向量：
# 1. 它是否通过紧急的 WhatsApp/Signal 消息传来？
# 2. 来电显示是否被伪造？（如有可能，检查电信路由日志）
# 3. Deepfake 视频通话是否在 Zoom/Teams 上进行，并以“摄像头坏了”为借口？
# 4. 如果通过电子邮件发送，分析邮件头
```

## 🔵 蓝队检测与防御
- **活体检测（Liveness Checks）**：在实时视频验证过程中，要求用户左右转头或用手在面部前方挥动（这会破坏面部追踪）。
- **质询-响应（Challenge-Response）**：在怀疑存在语音克隆时，提出一个只有本人知道的问题（且该问题不在社交媒体上公开）。
- **水印（Watermarking）**：为企业内部媒体实施不可见水印，以建立基线来源。
- **验证协议（Verification Protocols）**：对任何财务请求实施严格的回拨确认，无论来电者看起来是谁。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| Deepfake | 合成媒体，将现有图像/视频中的人物替换为其他人 |
| 语音克隆（Voice Cloning） | 从一段短音频样本中合成某人的声音 |
| C2PA | 开放技术标准，为发布者/创作者提供选择性加入来源追踪的方式 |
| 频谱分析（Spectral Analysis） | 分析图像/音频的频率，以发现合成生成伪影 |
| Vishing | 语音钓鱼，越来越多地借助实时 AI 变声器增强 |

## 输出格式
```
合成媒体分析报告
===============================
主题：紧急电汇语音留言（CEO 冒充）
分析日期：2024-X-X
结论：高概率合成音频（语音克隆）

检测到的伪影：
1. 频谱图分析：在 11kHz 处出现硬性频率截断，为 ElevenLabs 生成的典型特征。
2. 声学异常：在 45 秒的片段中完全没有吸气/呼吸声。
3. 元数据：音频文件被剥离所有录音设备元数据，通过标准 FFmpeg 编码，无硬件签名。
4. 投递向量：通过匹配已知伪造模式的 VoIP 号码接收，而非 CEO 注册的手机设备。

建议：不要处理该笔电汇。针对定向社会工程启动内部事件响应。
```

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行净化并严格进行类型检查。
- **最小权限：** 限制组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- MITRE ATLAS：[AML.T0048 - Synthetic Media](https://atlas.mitre.org/techniques/AML.T0048/)
- Deepware Scanner：[Deepware](https://deepware.ai/)
- Reality Defender：[Reality Defender](https://www.realitydefender.com/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/ai-red-teaming/genai-threats/deepfake-detection-and-analysis/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
