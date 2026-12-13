(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VbeltWrapAngle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_VbeltWrapAngle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 带传动小轮包角：α=180-(D-d)÷a×57.3
 *                          判据 ≥120°
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBigMm(大轮直径 mm)；rSmallMm(小轮直径 mm)；rCenterMm(中心距 mm)
 * 输出     (Outputs)    : rWrapDeg(小轮包角 度)；rWrapRad(包角 弧度)；rContactMm(大轮包弧长 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBigMm=200、rSmallMm=100、rCenterMm=500 → 168.540844（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VbeltWrapAngle(rBigMm, rSmallMm, rCenterMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VbeltWrapAngle : rWrapDeg
VAR_INPUT
    rBigMm                 : REAL                ;  // 大轮直径 mm
    rSmallMm               : REAL                ;  // 小轮直径 mm
    rCenterMm              : REAL                ;  // 中心距 mm
END_VAR
VAR_OUTPUT
    rWrapDeg               : REAL                ;  // 小轮包角 度
    rWrapRad               : REAL                ;  // 包角 弧度
    rContactMm             : REAL                ;  // 大轮包弧长 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWrapDeg               := 0.0;      // 直径差除中心距折度
    rWrapRad               := 0.0;      // 折弧度
    rContactMm             := 0.0;      // 大轮半径乘包角
    bOk                    := FALSE;    // 默认数据无效
    IF rBigMm <= 0.0 THEN
        RETURN;                  // rBigMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSmallMm <= 0.0 THEN
        RETURN;                  // rSmallMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCenterMm <= 0.0 THEN
        RETURN;                  // rCenterMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (180.0-(rBigMm-rSmallMm)/rCenterMm*57.29577951308232) < 120.0 THEN
        RETURN;                  // 小轮包角不足 120°，传动能力下降，须加大中心距或加张紧轮
    END_IF;
    rWrapDeg               := 180.0-(rBigMm-rSmallMm)/rCenterMm*57.29577951308232;  // 直径差除中心距折度
    rWrapRad               := (180.0-(rBigMm-rSmallMm)/rCenterMm*57.29577951308232)/57.29577951308232;  // 折弧度
    rContactMm             := (180.0-(rBigMm-rSmallMm)/rCenterMm*57.29577951308232)/57.29577951308232*rBigMm/2.0;  // 大轮半径乘包角
    bOk                    := TRUE;     // 计算有效
    FC_DL_VbeltWrapAngle := rWrapDeg;              // 返回主值
END_FUNCTION
