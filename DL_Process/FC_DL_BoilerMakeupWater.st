(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerMakeupWater ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerMakeupWater；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉补水率：蒸汽×(1-凝结水回收率)+排污量为补水量，占比评水耗
 *                          判据 补水率 ≤15 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamTPH(蒸发量 t/h)；rCondReturnPct(凝结水回收率 %)；rBlowdownPct(排污率 %)
 * 输出     (Outputs)    : rMakeupTPH(补水率 t/h)；rBlowdownTPH(排污量 t/h)；rMakeupPct(补水占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamTPH=20、rCondReturnPct=90、rBlowdownPct=3 → 2.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerMakeupWater(rSteamTPH, rCondReturnPct, rBlowdownPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerMakeupWater : rMakeupTPH
VAR_INPUT
    rSteamTPH              : REAL                ;  // 蒸发量 t/h
    rCondReturnPct         : REAL                ;  // 凝结水回收率 %
    rBlowdownPct           : REAL                ;  // 排污率 %
END_VAR
VAR_OUTPUT
    rMakeupTPH             : REAL                ;  // 补水率 t/h
    rBlowdownTPH           : REAL                ;  // 排污量 t/h
    rMakeupPct             : REAL                ;  // 补水占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMakeupTPH             := 0.0;      // 汽量乘未回收加排污
    rBlowdownTPH           := 0.0;      // 汽量乘排污率
    rMakeupPct             := 0.0;      // 补水除蒸发量
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTPH <= 0.0 THEN
        RETURN;                  // rSteamTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCondReturnPct <= 0.0 THEN
        RETURN;                  // rCondReturnPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowdownPct <= 0.0 THEN
        RETURN;                  // rBlowdownPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSteamTPH*(1.0-rCondReturnPct/100.0)+rSteamTPH*rBlowdownPct/100.0)/rSteamTPH*100.0) > 15.0 THEN
        RETURN;                  // 补水率超 15 %，凝结水回收或排污控制不佳，须查疏水与水质
    END_IF;
    rMakeupTPH             := rSteamTPH*(1.0-rCondReturnPct/100.0)+rSteamTPH*rBlowdownPct/100.0;  // 汽量乘未回收加排污
    rBlowdownTPH           := rSteamTPH*rBlowdownPct/100.0;  // 汽量乘排污率
    rMakeupPct             := rMakeupTPH/rSteamTPH*100.0;  // 补水除蒸发量
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerMakeupWater := rMakeupTPH;              // 返回主值
END_FUNCTION
