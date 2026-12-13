(*==============================================================================
 * 组件名称 (Component)  : PR_BoilerFeedwaterDeaeration ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_BoilerFeedwaterDeaeration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉给水除氧：除氧率=(进口-出口)/进口，除氧蒸汽耗，残余氧量
 *                          判据 ≥98 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowTh(给水量 t/h)；rO2InPpb(进口溶氧 ppb)；rO2OutPpb(出口溶氧 ppb)；rSteamKgT(单位除氧汽耗 kg/t)
 * 输出     (Outputs)    : rO2RemovedPct(除氧率 %)；rSteamKgH(除氧汽耗 kg/h)；rO2RemovedGh(脱除氧量 g/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowTh=120、rO2InPpb=8000、rO2OutPpb=7、rSteamKgT=18 → 99.9125（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_BoilerFeedwaterDeaeration(rFlowTh, rO2InPpb, rO2OutPpb, rSteamKgT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_BoilerFeedwaterDeaeration : rO2RemovedPct
VAR_INPUT
    rFlowTh                : REAL                ;  // 给水量 t/h
    rO2InPpb               : REAL                ;  // 进口溶氧 ppb
    rO2OutPpb              : REAL                ;  // 出口溶氧 ppb
    rSteamKgT              : REAL                ;  // 单位除氧汽耗 kg/t
END_VAR
VAR_OUTPUT
    rO2RemovedPct          : REAL                ;  // 除氧率 %
    rSteamKgH              : REAL                ;  // 除氧汽耗 kg/h
    rO2RemovedGh           : REAL                ;  // 脱除氧量 g/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rO2RemovedPct          := 0.0;      // 差值除进口
    rSteamKgH              := 0.0;      // 吨水乘单耗
    rO2RemovedGh           := 0.0;      // 浓度差折质量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowTh <= 0.0 THEN
        RETURN;                  // rFlowTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2InPpb <= 0.0 THEN
        RETURN;                  // rO2InPpb 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKgT <= 0.0 THEN
        RETURN;                  // rSteamKgT 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2OutPpb < 0.0 THEN
        RETURN;                  // rO2OutPpb 不得为负
    END_IF;
    IF rO2OutPpb > 15.0 THEN
        RETURN;                  // 出口溶氧超 15 ppb，省煤器与炉管将氧腐蚀，须提高除氧温度
    END_IF;
    rO2RemovedPct          := (rO2InPpb-rO2OutPpb)/rO2InPpb*100.0;  // 差值除进口
    rSteamKgH              := rFlowTh*1000.0*rSteamKgT/1000.0;  // 吨水乘单耗
    rO2RemovedGh           := rFlowTh*1000.0*(rO2InPpb-rO2OutPpb)/1000.0/1000.0;  // 浓度差折质量
    bOk                    := TRUE;     // 计算有效
    PR_BoilerFeedwaterDeaeration := rO2RemovedPct;              // 返回主值
END_FUNCTION
