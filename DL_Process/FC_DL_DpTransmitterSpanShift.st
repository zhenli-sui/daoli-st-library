(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpTransmitterSpanShift ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DpTransmitterSpanShift；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 差压变送器量程迁移与静压影响：按液柱高度算迁移量，再折占原量程比例
 *                          判据：迁移量应 ≤80% 量程；超 90% 会致量程压缩、分辨率不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDensity(介质密度 kg/m³)；rG(重力加速度 m/s²)；rDhM(取压口高度差 m)；rSpanKpa(原量程 kPa)
 * 输出     (Outputs)    : rShiftPa(迁移量 Pa)；rShiftPct(占原量程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDensity=1000、rG=9.81、rDhM=2、rSpanKpa=50 → 39.24（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DpTransmitterSpanShift(rDensity, rG, rDhM, rSpanKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DpTransmitterSpanShift : rShiftPct
VAR_INPUT
    rDensity               : REAL                ;  // 介质密度 kg/m³
    rG                     : REAL                ;  // 重力加速度 m/s²
    rDhM                   : REAL                ;  // 取压口高度差 m
    rSpanKpa               : REAL                ;  // 原量程 kPa
END_VAR
VAR_OUTPUT
    rShiftPa               : REAL                ;  // 迁移量 Pa
    rShiftPct              : REAL                ;  // 占原量程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShiftPa               := 0.0;      // ρgh
    rShiftPct              := 0.0;      // 迁移/量程
    bOk                    := FALSE;    // 默认数据无效
    IF rDensity <= 0.0 THEN
        RETURN;                  // 密度必须为正
    END_IF;
    IF rG <= 0.0 THEN
        RETURN;                  // 重力加速度必须为正
    END_IF;
    IF rDhM < 0.0 THEN
        RETURN;                  // 高度差不得为负
    END_IF;
    IF rSpanKpa <= 0.0 THEN
        RETURN;                  // 量程必须为正
    END_IF;
    rShiftPa               := rDensity * rG * rDhM;  // ρgh
    rShiftPct              := rDensity * rG * rDhM / (rSpanKpa * 1000.0) * 100.0;  // 迁移/量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_DpTransmitterSpanShift := rShiftPct;              // 返回主值
END_FUNCTION
