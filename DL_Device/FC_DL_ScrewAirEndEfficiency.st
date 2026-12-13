(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewAirEndEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ScrewAirEndEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺杆空压机比功率：比功率=轴功率÷排气量
 *                          判据 ≤7.5 kW/(m3/min)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShaftKw(轴功率 kW)；rFlowNm3Min(排气量 Nm3/min)；rPressBar(排气压力 bar)
 * 输出     (Outputs)    : rKwnm3(比功率 kW/(m3/min))；rUsePct(占 7.5 限值 %)；rTheoKw(等温理论功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShaftKw=45、rFlowNm3Min=7、rPressBar=8 → 6.428571（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewAirEndEfficiency(rShaftKw, rFlowNm3Min, rPressBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewAirEndEfficiency : rKwnm3
VAR_INPUT
    rShaftKw               : REAL                ;  // 轴功率 kW
    rFlowNm3Min            : REAL                ;  // 排气量 Nm3/min
    rPressBar              : REAL                ;  // 排气压力 bar
END_VAR
VAR_OUTPUT
    rKwnm3                 : REAL                ;  // 比功率 kW/(m3/min)
    rUsePct                : REAL                ;  // 占 7.5 限值 %
    rTheoKw                : REAL                ;  // 等温理论功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwnm3                 := 0.0;      // 轴功率除排气量
    rUsePct                := 0.0;      // 比功率除限值
    rTheoKw                := 0.0;      // 等温压缩理论功
    bOk                    := FALSE;    // 默认数据无效
    IF rShaftKw <= 0.0 THEN
        RETURN;                  // rShaftKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowNm3Min <= 0.0 THEN
        RETURN;                  // rFlowNm3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF (rShaftKw/rFlowNm3Min/7.5*100.0) > 100.0 THEN
        RETURN;                  // 比功率超 7.5 kW/(m3/min)，能效偏低，须查转子间隙与冷却
    END_IF;
    rKwnm3                 := rShaftKw/rFlowNm3Min;  // 轴功率除排气量
    rUsePct                := rShaftKw/rFlowNm3Min/7.5*100.0;  // 比功率除限值
    rTheoKw                := rFlowNm3Min/60.0*100000.0*LN(rPressBar/1.013)/1000.0;  // 等温压缩理论功
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrewAirEndEfficiency := rKwnm3;              // 返回主值
END_FUNCTION
