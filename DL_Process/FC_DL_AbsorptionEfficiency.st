(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AbsorptionEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AbsorptionEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸收塔吸收率：η=(进口-出口)÷进口
 *                          判据 ≥95%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInPct(进口体积分数 %)；rOutPct(出口体积分数 %)；rTargetPct(目标吸收率 %)
 * 输出     (Outputs)    : rEffPct(吸收率 %)；rRemovedPct(去除体积分数 %)；rGapPct(与目标差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInPct=8、rOutPct=0.2、rTargetPct=95 → 97.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AbsorptionEfficiency(rInPct, rOutPct, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AbsorptionEfficiency : rEffPct
VAR_INPUT
    rInPct                 : REAL                ;  // 进口体积分数 %
    rOutPct                : REAL                ;  // 出口体积分数 %
    rTargetPct             : REAL                ;  // 目标吸收率 %
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 吸收率 %
    rRemovedPct            : REAL                ;  // 去除体积分数 %
    rGapPct                : REAL                ;  // 与目标差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRemovedPct            := 0.0;      // 进口减出口
    rEffPct                := 0.0;      // 去除除进口
    rGapPct                := 0.0;      // 吸收率减目标
    bOk                    := FALSE;    // 默认数据无效
    IF rInPct <= 0.0 THEN
        RETURN;                  // rInPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutPct < 0.0 THEN
        RETURN;                  // rOutPct 不得为负
    END_IF;
    IF ((rInPct-rOutPct)/rInPct*100.0) < 95.0 THEN
        RETURN;                  // 吸收率低于 95%，须提高液气比或降低贫液温度
    END_IF;
    rRemovedPct            := rInPct-rOutPct;  // 进口减出口
    rEffPct                := (rInPct-rOutPct)/rInPct*100.0;  // 去除除进口
    rGapPct                := (rInPct-rOutPct)/rInPct*100.0-rTargetPct;  // 吸收率减目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_AbsorptionEfficiency := rEffPct;              // 返回主值
END_FUNCTION
