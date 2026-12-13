# -*- coding: utf-8 -*-
"""R194 D 路径批（AUTHOR 主创，6 件）：控制算法 / 诊断 / 功能安全 / 数据结构 / 批处理。"""
import _r194_fam  # noqa: F401  注册族

ITEMS = [
    ("d01", "FC_DL_ImcLambdaPidGain", "DL_Algo", "FC",
     "一阶加纯滞后对象的 IMC-λ 整定：给出比例增益 Kc、积分时间 Ti 与微分滤波时间 Tf，λ 越大越保守。",
     ["控制", "内模", "增益", "整定", "PID"],
     dict(rK=1.8, rTau=12.0, rTheta=3.0, rLam=4.0)),

    ("d02", "FC_DL_ExternalResetBackCalcGain", "DL_Algo", "FC",
     "积分饱和外部复位（反算）的跟踪时间常数取 Ti 与 Td 的几何平均，输出反算增益 1/Tt。",
     ["控制", "积分饱和", "外部复位", "反算", "跟踪"],
     dict(rTi=20.0, rTd=5.0)),

    ("d03", "FC_DL_DiagTransmitterSpanShift", "DL_Process", "FC",
     "变送器 4~20 mA 折算后先扣零点偏差（%Span）再按满度偏差缩放，用于量程迁移后的读数校正与断线判别。",
     ["诊断", "变送器", "满度偏差", "线性化", "电流环"],
     dict(rMa=12.0, rZ=0.0, rSpan=1000.0, rE0=1.5, rF=0.8)),

    ("d04", "FC_DL_SilProofTestMaintInterval", "DL_Process", "FC",
     "由验证测试覆盖率与目标 PFDavg 反算允许的验证测试维护间隔，覆盖率越高允许间隔越长。",
     ["功能安全", "覆盖率", "验证周期", "周期测试", "降级"],
     dict(rLam=2.0E-6, rPtc=90.0, rMt=8.0, rPfd=1.0E-3)),

    ("d05", "FC_DL_BitFieldMaskOffset", "DL_Base", "FC",
     "位域打包的基础换算：由字段起始位与宽度给出起始字节、字节内位偏移与 DWORD 掩码。",
     ["数据结构", "位域", "掩码", "偏移", "打包"],
     dict(iStart=13, iWidth=5)),

    ("d06", "FC_DL_BatchLotCheckDigit", "DL_Algo", "FC",
     "六位批次序列号按权 2~7 加权求和后模 11 得校验位，用于批次追溯码的录入校验。",
     ["批处理", "批次", "校验位", "追溯", "序列号"],
     dict(diSerial=123456)),
]
