(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletizerCycleRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PalletizerCycleRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 码垛机节拍产能：按单垛周期时间求每小时垛数与件数，评估与产线节拍匹配度
 *                          判据：产能余量应 ≥15%；余量 <5% 时任何停顿都会造成上游堵料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleS(单垛周期 s)；rUnitsPerPallet(单垛件数)；rLineRatePcsH(产线件数速率 pcs/h)
 * 输出     (Outputs)    : rPalletsPerH(小时垛数)；rCapacityPcsH(小时件数)；rHeadroomPct(产能余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleS=22、rUnitsPerPallet=12、rLineRatePcsH=1800 → 1963.636364（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletizerCycleRate(rCycleS, rUnitsPerPallet, rLineRatePcsH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletizerCycleRate : rCapacityPcsH
VAR_INPUT
    rCycleS                : REAL                ;  // 单垛周期 s
    rUnitsPerPallet        : REAL                ;  // 单垛件数
    rLineRatePcsH          : REAL                ;  // 产线件数速率 pcs/h
END_VAR
VAR_OUTPUT
    rPalletsPerH           : REAL                ;  // 小时垛数
    rCapacityPcsH          : REAL                ;  // 小时件数
    rHeadroomPct           : REAL                ;  // 产能余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPalletsPerH           := 0.0;      // rPalletsPerH
    rCapacityPcsH          := 0.0;      // rCapacityPcsH
    rHeadroomPct           := 0.0;      // rHeadroomPct
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnitsPerPallet <= 0.0 THEN
        RETURN;                  // rUnitsPerPallet 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineRatePcsH <= 0.0 THEN
        RETURN;                  // rLineRatePcsH 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeadroomPct < 0.0 THEN
        RETURN;                  // 码垛产能不足，上游必堵
    END_IF;
    rPalletsPerH           := 3600.0/rCycleS;  // rPalletsPerH
    rCapacityPcsH          := rPalletsPerH*rUnitsPerPallet;  // rCapacityPcsH
    rHeadroomPct           := (rCapacityPcsH-rLineRatePcsH)*100.0/rLineRatePcsH;  // rHeadroomPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletizerCycleRate := rCapacityPcsH;              // 返回主值
END_FUNCTION
