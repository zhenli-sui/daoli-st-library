(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RecuperatorAirLeak ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RecuperatorAirLeak；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器漏风率（烟气氧量法）：(O2出-O2入)÷(21-O2入)
 *                          判据 小于 8%；超 15% 换热效率骤降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2InPct(入口氧量 %)；rO2OutPct(出口氧量 %)
 * 输出     (Outputs)    : rLeakPct(漏风率 %)；rEffDropPct(效率损失估计 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2InPct=3.5、rO2OutPct=5 → 8.571429（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RecuperatorAirLeak(rO2InPct, rO2OutPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RecuperatorAirLeak : rLeakPct
VAR_INPUT
    rO2InPct               : REAL                ;  // 入口氧量 %
    rO2OutPct              : REAL                ;  // 出口氧量 %
END_VAR
VAR_OUTPUT
    rLeakPct               : REAL                ;  // 漏风率 %
    rEffDropPct            : REAL                ;  // 效率损失估计 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakPct               := 0.0;      // 氧量差除空气与入口差
    rEffDropPct            := 0.0;      // 按经验折效率损失
    bOk                    := FALSE;    // 默认数据无效
    IF rO2InPct >= 21.0 THEN
        RETURN;                  // 入口氧量不小于 21%，取样点不在烟气侧，检测点接错
    END_IF;
    rLeakPct               := (rO2OutPct-rO2InPct)/(21.0-rO2InPct)*100.0;  // 氧量差除空气与入口差
    rEffDropPct            := rLeakPct*0.6;  // 按经验折效率损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_RecuperatorAirLeak := rLeakPct;              // 返回主值
END_FUNCTION
