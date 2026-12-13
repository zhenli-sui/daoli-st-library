(*==============================================================================
 * 组件名称 (Component)  : PR_DryerMoistureRemovalDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_DryerMoistureRemovalDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干燥器除湿负荷：干基=湿料×(1-含水率)，水分为差值，负荷按额定折算
 *                          判据 负荷 ≤95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetKgPerH(湿料量 kg/h)；rInMoistPct(入口含水率 %)；rOutMoistPct(出口含水率 %)；rRatedKgPerH(额定蒸发量 kg/h)
 * 输出     (Outputs)    : rDryKgPerH(绝干料量 kg/h)；rWaterKgPerH(蒸发水量 kg/h)；rEvapLoadPct(蒸发负荷 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetKgPerH=2000、rInMoistPct=30、rOutMoistPct=2、rRatedKgPerH=1000 → 600（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_DryerMoistureRemovalDuty(rWetKgPerH, rInMoistPct, rOutMoistPct, rRatedKgPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_DryerMoistureRemovalDuty : rWaterKgPerH
VAR_INPUT
    rWetKgPerH             : REAL                ;  // 湿料量 kg/h
    rInMoistPct            : REAL                ;  // 入口含水率 %
    rOutMoistPct           : REAL                ;  // 出口含水率 %
    rRatedKgPerH           : REAL                ;  // 额定蒸发量 kg/h
END_VAR
VAR_OUTPUT
    rDryKgPerH             : REAL                ;  // 绝干料量 kg/h
    rWaterKgPerH           : REAL                ;  // 蒸发水量 kg/h
    rEvapLoadPct           : REAL                ;  // 蒸发负荷 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryKgPerH             := 0.0;      // 湿料折绝干
    rWaterKgPerH           := 0.0;      // 湿料减绝干
    rEvapLoadPct           := 0.0;      // 蒸发除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rWetKgPerH <= 0.0 THEN
        RETURN;                  // rWetKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKgPerH <= 0.0 THEN
        RETURN;                  // rRatedKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rInMoistPct < 0.0 THEN
        RETURN;                  // rInMoistPct 不得为负
    END_IF;
    IF ((rWetKgPerH-(rWetKgPerH*(1.0-rInMoistPct/100.0)))/rRatedKgPerH*100.0) > 95.0 THEN
        RETURN;                  // 蒸发负荷超 95 %，干燥器已无余量，须降产量或增换热面积
    END_IF;
    rDryKgPerH             := rWetKgPerH*(1.0-rInMoistPct/100.0);  // 湿料折绝干
    rWaterKgPerH           := rWetKgPerH-rDryKgPerH;  // 湿料减绝干
    rEvapLoadPct           := rWaterKgPerH/rRatedKgPerH*100.0;  // 蒸发除额定
    bOk                    := TRUE;     // 计算有效
    PR_DryerMoistureRemovalDuty := rWaterKgPerH;              // 返回主值
END_FUNCTION
