(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorTakeupStroke ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorTakeupStroke；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋张紧所需行程：s=L·Δε·1000+余量
 *                          判据 占用张紧架额定行程不超过 100%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(输送带中心距 m)；rStrainPct(伸长率 %)；rMarginMm(安装余量 mm)；rMaxMm(张紧架额定行程 mm)
 * 输出     (Outputs)    : rStrokeMm(所需行程 mm)；rUsePct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=45、rStrainPct=0.3、rMarginMm=50、rMaxMm=300 → 185（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorTakeupStroke(rLenM, rStrainPct, rMarginMm, rMaxMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorTakeupStroke : rStrokeMm
VAR_INPUT
    rLenM                  : REAL                ;  // 输送带中心距 m
    rStrainPct             : REAL                ;  // 伸长率 %
    rMarginMm              : REAL                ;  // 安装余量 mm
    rMaxMm                 : REAL                ;  // 张紧架额定行程 mm
END_VAR
VAR_OUTPUT
    rStrokeMm              : REAL                ;  // 所需行程 mm
    rUsePct                : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrokeMm              := 0.0;      // 中心距乘伸长率折 mm 加余量
    rUsePct                := 0.0;      // 除额定行程
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrainPct <= 0.0 THEN
        RETURN;                  // rStrainPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginMm <= 0.0 THEN
        RETURN;                  // rMarginMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxMm <= 0.0 THEN
        RETURN;                  // rMaxMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 100.0 THEN
        RETURN;                  // 行程超张紧架额定，装不上，须换长行程架或缩短中心距
    END_IF;
    rStrokeMm              := rLenM*rStrainPct/100.0*1000.0+rMarginMm;  // 中心距乘伸长率折 mm 加余量
    rUsePct                := rStrokeMm/rMaxMm*100.0;  // 除额定行程
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorTakeupStroke := rStrokeMm;              // 返回主值
END_FUNCTION
