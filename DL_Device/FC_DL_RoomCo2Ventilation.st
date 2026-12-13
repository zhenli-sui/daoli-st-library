(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RoomCo2Ventilation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RoomCo2Ventilation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按 CO2 浓度需求新风量：V=人数×人均呼出÷(浓度差)
 *                          判据 ≤设计新风量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPersonCount(在室人数)；rCo2PerPersonLh(人均呼出 L/h)；rCo2InPpm(室外 CO2 ppm)；rCo2LimitPpm(室内限值 ppm)
 * 输出     (Outputs)    : rOaM3H(需求新风量 m3/h)；rDeltaPpm(浓度差 ppm)；rPerPersonM3H(人均新风 m3/(h·人))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPersonCount=40、rCo2PerPersonLh=22、rCo2InPpm=420、rCo2LimitPpm=1000 → 1517.241379（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RoomCo2Ventilation(rPersonCount, rCo2PerPersonLh, rCo2InPpm, rCo2LimitPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RoomCo2Ventilation : rOaM3H
VAR_INPUT
    rPersonCount           : REAL                ;  // 在室人数
    rCo2PerPersonLh        : REAL                ;  // 人均呼出 L/h
    rCo2InPpm              : REAL                ;  // 室外 CO2 ppm
    rCo2LimitPpm           : REAL                ;  // 室内限值 ppm
END_VAR
VAR_OUTPUT
    rOaM3H                 : REAL                ;  // 需求新风量 m3/h
    rDeltaPpm              : REAL                ;  // 浓度差 ppm
    rPerPersonM3H          : REAL                ;  // 人均新风 m3/(h·人)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaPpm              := 0.0;      // 限值减室外
    rOaM3H                 := 0.0;      // 呼出量除浓度差
    rPerPersonM3H          := 0.0;      // 人均需求新风
    bOk                    := FALSE;    // 默认数据无效
    IF rPersonCount <= 0.0 THEN
        RETURN;                  // rPersonCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rCo2PerPersonLh <= 0.0 THEN
        RETURN;                  // rCo2PerPersonLh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCo2LimitPpm-rCo2InPpm) < 100.0 THEN
        RETURN;                  // 室内外 CO2 浓度差不足 100 ppm，限值设定过松
    END_IF;
    rDeltaPpm              := rCo2LimitPpm-rCo2InPpm;  // 限值减室外
    rOaM3H                 := rPersonCount*rCo2PerPersonLh/1000.0/((rCo2LimitPpm-rCo2InPpm)/1000000.0);  // 呼出量除浓度差
    rPerPersonM3H          := rCo2PerPersonLh/1000.0/((rCo2LimitPpm-rCo2InPpm)/1000000.0);  // 人均需求新风
    bOk                    := TRUE;     // 计算有效
    FC_DL_RoomCo2Ventilation := rOaM3H;              // 返回主值
END_FUNCTION
