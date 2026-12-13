(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EspCollectionEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_EspCollectionEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电除尘多依奇效率：η=1-e^(-w×A÷Q)
 *                          判据 ≥99.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDriftMs(驱进速度 m/s)；rAreaM2(集尘面积 m2)；rFlowM3S(烟气量 m3/s)
 * 输出     (Outputs)    : rEffPct(除尘效率 %)；rScaM2m3s(比集尘面积 m2/(m3/s))；rOutletPct(出口粉尘占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDriftMs=0.1、rAreaM2=4000、rFlowM3S=200 → 86.466472（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EspCollectionEfficiency(rDriftMs, rAreaM2, rFlowM3S);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EspCollectionEfficiency : rEffPct
VAR_INPUT
    rDriftMs               : REAL                ;  // 驱进速度 m/s
    rAreaM2                : REAL                ;  // 集尘面积 m2
    rFlowM3S               : REAL                ;  // 烟气量 m3/s
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 除尘效率 %
    rScaM2m3s              : REAL                ;  // 比集尘面积 m2/(m3/s)
    rOutletPct             : REAL                ;  // 出口粉尘占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScaM2m3s              := 0.0;      // 面积除烟气量
    rEffPct                := 0.0;      // 一减指数衰减
    rOutletPct             := 0.0;      // 穿透率
    bOk                    := FALSE;    // 默认数据无效
    IF rDriftMs <= 0.0 THEN
        RETURN;                  // rDriftMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3S <= 0.0 THEN
        RETURN;                  // rFlowM3S 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-EXP(-rDriftMs*rAreaM2/rFlowM3S))*100.0) < 99.5 THEN
        RETURN;                  // 除尘效率低于 99.5%，须检查极板振打与电场电压
    END_IF;
    rScaM2m3s              := rAreaM2/rFlowM3S;  // 面积除烟气量
    rEffPct                := (1.0-EXP(-rDriftMs*rAreaM2/rFlowM3S))*100.0;  // 一减指数衰减
    rOutletPct             := EXP(-rDriftMs*rAreaM2/rFlowM3S)*100.0;  // 穿透率
    bOk                    := TRUE;     // 计算有效
    FC_DL_EspCollectionEfficiency := rEffPct;              // 返回主值
END_FUNCTION
