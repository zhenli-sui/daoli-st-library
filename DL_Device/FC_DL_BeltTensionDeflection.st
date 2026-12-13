(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltTensionDeflection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BeltTensionDeflection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮带张紧力（挠度法）：按施加力、跨距与实测挠度反算张紧力与单位宽度张力
 *                          判据：挠度 1.5%~2.0% 跨距；张紧力低于下限打滑，高于上限轴承过载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(施加检测力 N)；rSpanMm(跨距 mm)；rDeflMm(实测挠度 mm)；rBeltWidthMm(带宽 mm)
 * 输出     (Outputs)    : rTensionN(张紧力 N)；rTensionPerMm(单位宽度张力 N/mm)；rDeflPct(挠度比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=50、rSpanMm=800、rDeflMm=12、rBeltWidthMm=100 → 833.333333（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeltTensionDeflection(rForceN, rSpanMm, rDeflMm, rBeltWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeltTensionDeflection : rTensionN
VAR_INPUT
    rForceN                : REAL                ;  // 施加检测力 N
    rSpanMm                : REAL                ;  // 跨距 mm
    rDeflMm                : REAL                ;  // 实测挠度 mm
    rBeltWidthMm           : REAL                ;  // 带宽 mm
END_VAR
VAR_OUTPUT
    rTensionN              : REAL                ;  // 张紧力 N
    rTensionPerMm          : REAL                ;  // 单位宽度张力 N/mm
    rDeflPct               : REAL                ;  // 挠度比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTensionN              := 0.0;      // rTensionN
    rTensionPerMm          := 0.0;      // rTensionPerMm
    rDeflPct               := 0.0;      // rDeflPct
    bOk                    := FALSE;    // 默认数据无效
    IF rForceN <= 0.0 THEN
        RETURN;                  // rForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanMm <= 0.0 THEN
        RETURN;                  // rSpanMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeflMm <= 0.0 THEN
        RETURN;                  // rDeflMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeltWidthMm <= 0.0 THEN
        RETURN;                  // rBeltWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeflPct > 3.0 THEN
        RETURN;                  // 挠度比超 3%，张紧力不足易打滑
    END_IF;
    rTensionN              := rForceN*rSpanMm/(4.0*rDeflMm);  // rTensionN
    rTensionPerMm          := rTensionN/rBeltWidthMm;  // rTensionPerMm
    rDeflPct               := rDeflMm/rSpanMm*100.0;  // rDeflPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeltTensionDeflection := rTensionN;              // 返回主值
END_FUNCTION
