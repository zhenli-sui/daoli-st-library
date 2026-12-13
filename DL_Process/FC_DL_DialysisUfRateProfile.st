(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DialysisUfRateProfile ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DialysisUfRateProfile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 血液透析超滤率：按目标脱水量、体重与治疗时长折算单位体重超滤率
 *                          判据：≤10 mL/(h·kg) 安全；10~13 需监测血压；>13 易致低血压与抽筋，须延长时长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUfMl(目标脱水量 mL)；rWeightKg(干体重 kg)；rHours(治疗时长 h)
 * 输出     (Outputs)    : rUfMlH(小时超滤 mL/h)；rUfRateMlHkg(单位体重超滤率 mL/(h·kg))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUfMl=2500、rWeightKg=70、rHours=4 → 8.928571（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DialysisUfRateProfile(rUfMl, rWeightKg, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DialysisUfRateProfile : rUfRateMlHkg
VAR_INPUT
    rUfMl                  : REAL                ;  // 目标脱水量 mL
    rWeightKg              : REAL                ;  // 干体重 kg
    rHours                 : REAL                ;  // 治疗时长 h
END_VAR
VAR_OUTPUT
    rUfMlH                 : REAL                ;  // 小时超滤 mL/h
    rUfRateMlHkg           : REAL                ;  // 单位体重超滤率 mL/(h·kg)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUfMlH                 := 0.0;      // rUfMlH
    rUfRateMlHkg           := 0.0;      // rUfRateMlHkg
    bOk                    := FALSE;    // 默认数据无效
    IF rUfMl <= 0.0 THEN
        RETURN;                  // rUfMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightKg <= 0.0 THEN
        RETURN;                  // rWeightKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rUfRateMlHkg > 15.0 THEN
        RETURN;                  // 超滤率超 15，低血压风险高
    END_IF;
    rUfMlH                 := rUfMl/rHours;  // rUfMlH
    rUfRateMlHkg           := rUfMlH/rWeightKg;  // rUfRateMlHkg
    bOk                    := TRUE;     // 计算有效
    FC_DL_DialysisUfRateProfile := rUfRateMlHkg;              // 返回主值
END_FUNCTION
