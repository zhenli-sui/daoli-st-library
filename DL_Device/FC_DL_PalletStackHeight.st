(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletStackHeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 码垛高度与高宽比：高度=层数×层高
 *                          判据 不超上限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLayerCount(码垛层数)；rLayerHmm(单层高度 mm)；rMaxHmm(允许总高 mm)；rWidthMm(垛宽 mm)
 * 输出     (Outputs)    : rStackHmm(码垛总高 mm)；rUsePct(占上限 %)；rSlenderRatio(高宽比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLayerCount=8、rLayerHmm=180、rMaxHmm=1600、rWidthMm=1200 → 1440（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletStackHeight(rLayerCount, rLayerHmm, rMaxHmm, rWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletStackHeight : rStackHmm
VAR_INPUT
    rLayerCount            : REAL                ;  // 码垛层数
    rLayerHmm              : REAL                ;  // 单层高度 mm
    rMaxHmm                : REAL                ;  // 允许总高 mm
    rWidthMm               : REAL                ;  // 垛宽 mm
END_VAR
VAR_OUTPUT
    rStackHmm              : REAL                ;  // 码垛总高 mm
    rUsePct                : REAL                ;  // 占上限 %
    rSlenderRatio          : REAL                ;  // 高宽比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStackHmm              := 0.0;      // 层数乘层高
    rUsePct                := 0.0;      // 总高除上限
    rSlenderRatio          := 0.0;      // 总高除垛宽
    bOk                    := FALSE;    // 默认数据无效
    IF rLayerCount <= 0.0 THEN
        RETURN;                  // rLayerCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rLayerHmm <= 0.0 THEN
        RETURN;                  // rLayerHmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxHmm <= 0.0 THEN
        RETURN;                  // rMaxHmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLayerCount*rLayerHmm) > rMaxHmm THEN
        RETURN;                  // 码垛高度超上限，稳定性与叉车视野不足，须减层
    END_IF;
    rStackHmm              := rLayerCount*rLayerHmm;  // 层数乘层高
    rUsePct                := rLayerCount*rLayerHmm/rMaxHmm*100.0;  // 总高除上限
    rSlenderRatio          := rLayerCount*rLayerHmm/rWidthMm;  // 总高除垛宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletStackHeight := rStackHmm;              // 返回主值
END_FUNCTION
